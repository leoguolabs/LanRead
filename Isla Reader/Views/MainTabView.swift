//
//  MainTabView.swift
//  LanRead
//
//  Created by 郭亮 on 2025/9/10.
//

import SwiftUI
import CoreData

private enum MainTab: String, CaseIterable, Hashable {
    case library, recommendations, progress, settings

    var label: String { NSLocalizedString("tab." + rawValue, comment: "") }

    var icon: String {
        switch self {
        case .library: return "books.vertical"
        case .recommendations: return "text.book.closed"
        case .progress: return "chart.line.uptrend.xyaxis"
        case .settings: return "gearshape"
        }
    }
}

struct MainTabView: View {
    @StateObject private var appSettings = AppSettings.shared
    @StateObject private var reminderCoordinator = ReadingReminderCoordinator.shared
    @StateObject private var updatePromptCoordinator = AppUpdatePromptCoordinator.shared
    @StateObject private var aiConsentManager = AIConsentManager.shared
    @StateObject private var achievementStore = AchievementStore.shared
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    @State private var selectedPhoneTab: MainTab = .library
    @State private var recommendationLink: RecommendationLink?
    @State private var recommendationReader: RecommendationReaderTarget?
    @State private var pendingRecommendationReader: RecommendationReaderTarget?
    @State private var recommendationSceneIsActive = false
    @State private var waitingForLaunchConsentDismissal = false
    @State private var reminderReaderTarget: ReaderLaunchTarget?
    @State private var handledContinueReadingRequestID = 0
    @State private var handledReminderTapRequestID = 0
    @State private var hasTriggeredLaunchUpdateCheck = false

    @FetchRequest(sortDescriptors: [], animation: .default)
    private var readingProgresses: FetchedResults<ReadingProgress>

    @FetchRequest(sortDescriptors: [], animation: .default)
    private var books: FetchedResults<Book>

    @FetchRequest(sortDescriptors: [], animation: .default)
    private var highlights: FetchedResults<Highlight>

    @FetchRequest(sortDescriptors: [], animation: .default)
    private var bookmarks: FetchedResults<Bookmark>

    private var achievementMetrics: AchievementMetrics {
        AchievementMetrics.current(
            readingProgresses: Array(readingProgresses),
            books: Array(books),
            highlights: Array(highlights),
            bookmarks: Array(bookmarks)
        )
    }
    
    var body: some View {
        appShell
        .id(handledContinueReadingRequestID)
        .lanReadGlassGroup(spacing: 26)
        .tint(LanReadColors.accent)
        .preferredColorScheme(appSettings.theme.colorScheme)
        .achievementCelebrationHost(store: achievementStore)
        .onChange(of: achievementMetrics) { metrics in
            achievementStore.evaluateAndPresent(metrics: metrics)
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: .NSManagedObjectContextDidSave,
                object: viewContext
            )
        ) { _ in
            evaluatePersistedAchievements(reason: "managed_object_context_saved")
        }
        .onChange(of: reminderCoordinator.continueReadingRequestID) { _ in
            processPendingContinueReadingRequestIfNeeded(isSceneActive: scenePhase == .active)
        }
        .onChange(of: aiConsentManager.isLaunchConsentPresented) { isPresented in
            if !isPresented {
                processPendingContinueReadingRequestIfNeeded(isSceneActive: scenePhase == .active)
            }
        }
        .onChange(of: reminderCoordinator.reminderTapRequestID) { _ in
            processPendingReminderTapIfNeeded(isSceneActive: scenePhase == .active)
        }
        .onChange(of: appSettings.language) { _ in
            guard appSettings.isReadingReminderEnabled else { return }
            Task {
                let goal = appSettings.dailyReadingGoal
                await ReadingReminderService.shared.refreshReminderIfNeeded(
                    isEnabled: true,
                    goalMinutes: goal,
                    hour: appSettings.readingReminderHour,
                    minute: appSettings.readingReminderMinute
                )
                await ReadingLiveActivityManager.shared.updateIfNeeded(
                    goalMinutes: goal,
                    minutesReadToday: ReadingDailyStatsStore.shared.todayReadingMinutes()
                )
            }
        }
        .onChange(of: appSettings.offersAds) { offersAds in
            if offersAds {
                AdPrivacy.shared.resumeIfNeeded()
            } else {
                AdPrivacy.shared.suspendRequests()
            }
        }
        .onChange(of: scenePhase) { phase in
            let isSceneActive = phase == .active
            recommendationSceneIsActive = isSceneActive
            DebugLogger.info("[LiveActivityFlow] scenePhase changed. phase=\(String(describing: phase)), isSceneActive=\(isSceneActive)")
            processPendingContinueReadingRequestIfNeeded(isSceneActive: isSceneActive)
            processPendingReminderTapIfNeeded(isSceneActive: isSceneActive)
            if isSceneActive {
                if !aiConsentManager.isLaunchConsentPresented && !waitingForLaunchConsentDismissal {
                    AdPrivacy.shared.resumeIfNeeded()
                }
                AdPrivacy.shared.updateTrackingStatus()
                presentPendingRecommendationReader()
                updatePromptCoordinator.checkForUpdateIfNeeded(trigger: .foreground)
            }
        }
        .onAppear {
            recommendationSceneIsActive = scenePhase == .active
            evaluatePersistedAchievements(reason: "main_tab_appeared")
            guard !hasTriggeredLaunchUpdateCheck else { return }
            hasTriggeredLaunchUpdateCheck = true
            aiConsentManager.presentLaunchConsentIfNeeded()
            waitingForLaunchConsentDismissal = aiConsentManager.isLaunchConsentPresented
            if !waitingForLaunchConsentDismissal && scenePhase == .active {
                AdPrivacy.shared.resumeIfNeeded()
            }
            processPendingContinueReadingRequestIfNeeded(isSceneActive: scenePhase == .active)
            presentPendingRecommendationReader()
            updatePromptCoordinator.checkForUpdateIfNeeded(trigger: .launch)
        }
        .onOpenURL { url in
            if let id = RecommendationCatalog.workID(from: url) {
                let parameters = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
                let language = parameters.first { $0.name == "lang" }?.value
                let read = parameters.first { $0.name == "read" }?.value
                let chapterIndex = read.flatMap(Int.init).flatMap { $0 > 0 ? $0 - 1 : nil }
                selectedPhoneTab = .recommendations
                recommendationLink = RecommendationLink(workID: id, language: language, chapterIndex: chapterIndex,
                                                        showOverview: read == "overview")
                return
            }
            if ReadingReminderService.shared.isContinueReadingURL(url) {
                reminderCoordinator.requestContinueReading(triggeredByReminder: false)
                return
            }

            guard ExternalBookImportDispatcher.isSupportedBookURL(url) else {
                DebugLogger.info("MainTabView: 忽略不支持的 URL: \(url.absoluteString)")
                return
            }

            DebugLogger.info("MainTabView: 收到外部书籍导入请求: \(url.absoluteString)")
            selectedPhoneTab = .library
            ExternalBookImportDispatcher.post(url: url)
        }
        .fullScreenCover(item: $reminderReaderTarget, onDismiss: presentPendingRecommendationReader) { target in
            NavigationStack {
                ReaderView(book: target.book)
                    .navigationBarHidden(true)
            }
            .environment(\.managedObjectContext, viewContext)
        }
        .fullScreenCover(item: $recommendationReader) { target in
            Group {
                if target.showOverview {
                    SummarySkimmingContainer(book: target.book, onCloseSummary: { recommendationReader = nil })
                } else {
                    SkimmingModeView(book: target.book, startingChapterIndex: target.chapterIndex,
                                     onClose: { recommendationReader = nil })
                }
            }
            .environment(\.managedObjectContext, viewContext)
        }
        .sheet(isPresented: $aiConsentManager.isLaunchConsentPresented, onDismiss: {
            waitingForLaunchConsentDismissal = false
            AdPrivacy.shared.resumeIfNeeded()
            presentPendingRecommendationReader()
        }) {
            AIPrivacyLaunchConsentSheet(
                onAllow: { dontShowAgain, host in
                    aiConsentManager.recordConsentDecision(granted: true, suppressFutureLaunchPrompt: dontShowAgain, host: host)
                },
                onDecline: { dontShowAgain in
                    aiConsentManager.recordConsentDecision(granted: false, suppressFutureLaunchPrompt: dontShowAgain)
                }
            )
        }
        .alert(item: $updatePromptCoordinator.activePrompt) { prompt in
            if prompt.isMandatory {
                return Alert(
                    title: Text(prompt.title),
                    message: Text(prompt.message),
                    dismissButton: .default(Text(NSLocalizedString("update.prompt.update_now", comment: ""))) {
                        openStore(for: prompt)
                        updatePromptCoordinator.consumePrompt()
                    }
                )
            }

            return Alert(
                title: Text(prompt.title),
                message: Text(prompt.message),
                primaryButton: .default(Text(NSLocalizedString("update.prompt.update_now", comment: ""))) {
                    openStore(for: prompt)
                    updatePromptCoordinator.consumePrompt()
                },
                secondaryButton: .cancel(Text(NSLocalizedString("update.prompt.later", comment: ""))) {
                    updatePromptCoordinator.consumePrompt()
                }
            )
        }
    }

    private func evaluatePersistedAchievements(reason: String) {
        do {
            let metrics = try AchievementMetrics.current(in: viewContext)
            achievementStore.evaluateAndPresent(metrics: metrics)
        } catch {
            DebugLogger.error(
                "AchievementSystem: 读取运行指标失败，reason=\(reason)",
                error: error
            )
        }
    }

    private func openRecommendationReader(_ target: RecommendationReaderTarget) {
        pendingRecommendationReader = target
        presentPendingRecommendationReader()
    }

    private func presentPendingRecommendationReader() {
        // The consent sheet's dismissal closure can retain the scene phase from launch.
        guard let target = pendingRecommendationReader, recommendationSceneIsActive,
              hasTriggeredLaunchUpdateCheck, reminderReaderTarget == nil,
              !aiConsentManager.isLaunchConsentPresented, !waitingForLaunchConsentDismissal else { return }
        pendingRecommendationReader = nil
        recommendationReader = target
    }

    @ViewBuilder
    private var appShell: some View {
        // Max-size iPhones become regular width in landscape. Keep their tab
        // hierarchy mounted so rotating never drops the open map or book.
        if UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular {
            NavigationSplitView {
                List(MainTab.allCases, id: \.self, selection: Binding<MainTab?>(get: { selectedPhoneTab }, set: { if let tab = $0 { selectedPhoneTab = tab } })) { tab in
                    NavigationLink(value: tab) {
                        Label(tab.label, systemImage: tab.icon)
                            .foregroundStyle(selectedPhoneTab == tab ? LanReadColors.accent : LanReadColors.ink)
                    }
                    .listRowBackground(Capsule().fill(selectedPhoneTab == tab ? LanReadColors.selection : Color.clear))
                }
                .lanReadList()
                .navigationTitle(NSLocalizedString("app.name", comment: ""))
            } detail: {
                destination(selectedPhoneTab)
            }
        } else {
            TabView(selection: $selectedPhoneTab) {
                ForEach(MainTab.allCases, id: \.self) { tab in
                    destination(tab)
                        .tag(tab)
                        .tabItem { Label(tab.label, systemImage: tab.icon) }
                }
            }
        }
    }

    @ViewBuilder
    private func destination(_ tab: MainTab) -> some View {
        switch tab {
        case .library: LibraryView()
        case .recommendations:
            RecommendationsView(link: $recommendationLink, openReader: openRecommendationReader)
        case .progress: ReadingProgressView()
        case .settings: SettingsView()
        }
    }

    private func processPendingContinueReadingRequestIfNeeded(isSceneActive: Bool) {
        guard isSceneActive else {
            DebugLogger.info("[LiveActivityFlow] Skipped continue reading handling because scene is not active.")
            return
        }
        let requestID = reminderCoordinator.continueReadingRequestID
        guard requestID > handledContinueReadingRequestID, !aiConsentManager.isLaunchConsentPresented else {
            return
        }

        handledContinueReadingRequestID = requestID
        selectedPhoneTab = .library
        if let book = ReadingReminderCoordinator.mostRecentlyReadBook(in: readingProgresses),
           reminderReaderTarget?.book.objectID != book.objectID {
            reminderReaderTarget = ReaderLaunchTarget(book: book)
        }
    }

    private func processPendingReminderTapIfNeeded(isSceneActive: Bool) {
        guard isSceneActive else {
            DebugLogger.info("[LiveActivityFlow] Skipped reminder tap handling because scene is not active.")
            return
        }
        let requestID = reminderCoordinator.reminderTapRequestID
        guard requestID > handledReminderTapRequestID else {
            return
        }

        handledReminderTapRequestID = requestID
        let minutesReadToday = ReadingDailyStatsStore.shared.todayReadingMinutes()
        DebugLogger.info(
            "[LiveActivityFlow] Reminder tap request accepted. Preparing to start Live Activity. " +
            "requestID=\(requestID), goalMinutes=\(appSettings.dailyReadingGoal), " +
            "minutesReadToday=\(minutesReadToday), " +
            "reminder=\(appSettings.readingReminderHour):\(String(format: "%02d", appSettings.readingReminderMinute))"
        )
        Task {
            await ReadingLiveActivityManager.shared.startForTonightIfNeeded(
                goalMinutes: appSettings.dailyReadingGoal,
                minutesReadToday: minutesReadToday,
                reminderHour: appSettings.readingReminderHour,
                reminderMinute: appSettings.readingReminderMinute,
                deepLink: ReadingReminderConstants.defaultDeepLink
            )
        }
    }

    private func openStore(for prompt: AppUpdatePrompt) {
        openURL(prompt.appStoreURL) { accepted in
            guard !accepted else { return }
            guard let fallbackURL = Self.makeStoreFallbackURL(from: prompt.appStoreURL) else { return }
            openURL(fallbackURL)
        }
    }

    private static func makeStoreFallbackURL(from url: URL) -> URL? {
        guard url.scheme?.lowercased() == "itms-apps" else { return nil }
        let raw = url.absoluteString
        let fallbackRaw = raw.replacingOccurrences(of: "itms-apps://", with: "https://")
        return URL(string: fallbackRaw)
    }
}

struct AIPrivacyLaunchConsentSheet: View {
    @State private var dontShowAgain = false
    @State private var providerDisclosureText: String = LocalizationHelper.localizedString(
        "ai.consent.launch.third_party_provider_loading",
        comment: ""
    )

    @State private var approvedHost: String?
    @State private var loadAttempt = 0
    @State private var loadFailed = false

    let onAllow: (Bool, String) -> Void
    let onDecline: (Bool) -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(localized("ai.consent.launch.intro"))
                            .font(.subheadline)
                            .foregroundColor(LanReadColors.secondary)

                        VStack(alignment: .leading, spacing: 10) {
                            consentLine(icon: "person.text.rectangle", text: localized("ai.consent.launch.usage"))
                            consentLine(icon: "server.rack", text: localized("ai.consent.launch.location"))
                            consentLine(icon: "link", text: localized("ai.consent.launch.third_party"))
                            consentLine(icon: "building.2", text: providerDisclosureText)
                            consentLine(icon: "checkmark.seal", text: localized("ai.consent.launch.explicit_permission"))
                        }

                        Link(destination: privacyPolicyURL) {
                            Text(localized("ai.consent.launch.privacy_policy_link"))
                                .font(.subheadline)
                                .foregroundStyle(LanReadColors.accent)
                        }

                        Text(localized("ai.consent.launch.manage_in_settings"))
                            .font(.footnote)
                            .foregroundColor(LanReadColors.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 16)
                }

                VStack(spacing: 12) {
                    Toggle(isOn: $dontShowAgain) {
                        Text(localized("ai.consent.launch.dont_show_again"))
                            .font(.subheadline)
                    }
                    .toggleStyle(.switch)

                    if loadFailed {
                        Button(localized("ai.summary.error.retry")) { loadAttempt += 1 }
                    }
                    Button(action: {
                        if let approvedHost { onAllow(dontShowAgain, approvedHost) }
                    }) {
                        Text(localized("ai.consent.launch.allow"))
                            .font(.headline)
                            .foregroundStyle(LanReadColors.paper)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(LanReadColors.accent, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(approvedHost == nil)
                    .opacity(approvedHost == nil ? 0.5 : 1)
                    .accessibilityIdentifier("ai.consent.allow")

                    Button(action: { onDecline(dontShowAgain) }) {
                        Text(localized("ai.consent.launch.decline"))
                            .font(.headline)
                            .foregroundStyle(LanReadColors.accent)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(LanReadColors.selection, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("ai.consent.decline")
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .lanReadPage()
            .navigationTitle(localized("ai.consent.launch.title"))
            .navigationBarTitleDisplayMode(.inline)
        }
        .interactiveDismissDisabled(true)
        .task(id: loadAttempt) {
            approvedHost = nil
            loadFailed = false
            providerDisclosureText = localized("ai.consent.launch.third_party_provider_loading")
            let descriptor = await AIConfig.currentProviderDescriptor()
            guard !Task.isCancelled else { return }
            if descriptor.isUnknown {
                loadFailed = true
                providerDisclosureText = localized("ai.consent.launch.third_party_provider_unknown")
                return
            }

            let format = localized("ai.consent.launch.third_party_provider_format")
            var disclosureText = String(format: format, descriptor.displayNameWithHost)
            if let endpointLocation = descriptor.endpointLocation {
                let locationDescription = localized(endpointLocation.descriptionLocalizationKey)
                let locationFormat = localized("ai.consent.launch.third_party_provider_location_format")
                disclosureText += "\n" + String(format: locationFormat, locationDescription)
            }
            providerDisclosureText = disclosureText
            approvedHost = descriptor.host
        }
    }

    private func consentLine(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(LanReadColors.accent)
                .frame(width: 18)
            Text(text)
                .font(.subheadline)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .frame(maxWidth: .infinity, alignment: .leading)
                .layoutPriority(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func localized(_ key: String) -> String {
        LocalizationHelper.localizedString(key, comment: "")
    }

    private var privacyPolicyURL: URL {
        AppSettings.shared.language.privacyPolicyURL
    }
}

#Preview {
    MainTabView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
        .environmentObject(NotionSessionManager.shared)
}

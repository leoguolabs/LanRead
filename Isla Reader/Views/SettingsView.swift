//
//  SettingsView.swift
//  LanRead
//
//  Created by 郭亮 on 2025/9/10.
//

import CoreData
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @StateObject private var appSettings = AppSettings.shared
    @StateObject private var aiConsentManager = AIConsentManager.shared
    @ObservedObject private var discussions = DiscussionPreferences.shared
    @EnvironmentObject private var notionSessionManager: NotionSessionManager
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.locale) private var locale
    @State private var minutesReadToday = 0
    @State private var showingAbout = false
    @State private var showingDataManagement = false
    @State private var showingNotionAuth = false
    @State private var reminderAlert: DataAlert?
    @State private var aiProviderDisplayText = NSLocalizedString("settings.ai_privacy.provider_loading", comment: "")
    private let settingsRowIconSpacing: CGFloat = 12
    private let settingsRowIconWidth: CGFloat = 20
    
    var body: some View {
        NavigationStack {
            List {
                profileSection

                Section(NSLocalizedString("settings.general", comment: "")) {
                    HStack {
                        settingsRowLabel(
                            NSLocalizedString("settings.language", comment: ""),
                            systemImage: "globe"
                        )
                        Spacer()
                        Picker("", selection: $appSettings.language) {
                            ForEach(AppLanguage.allCases, id: \.rawValue) { lang in
                                Text(lang.displayName).tag(lang)
                            }
                        }
                        .pickerStyle(.menu)
                        .accessibilityIdentifier("settings.language.picker")
                    }
                    
                    HStack {
                        settingsRowLabel(
                            NSLocalizedString("settings.translation.target_language", comment: ""),
                            systemImage: "character.bubble"
                        )
                        Spacer()
                        Picker("", selection: $appSettings.translationLanguage) {
                            ForEach(AppLanguage.allCases, id: \.rawValue) { lang in
                                Text(lang.displayName).tag(lang)
                            }
                        }
                        .pickerStyle(.menu)
                        .accessibilityIdentifier("settings.translation.picker")
                    }
                }
                // Rebuild both menus so the unselected “Follow System” item uses the new interface language.
                .id(appSettings.language)
                .listRowBackground(LanReadColors.surface)
                
                // Reading Settings
                Section(NSLocalizedString("reading.settings.title", comment: "")) {
                    NavigationLink(destination: ReadingSettingsView()) {
                        settingsRowLabel(
                            NSLocalizedString("settings.reading_preferences", comment: ""),
                            systemImage: "textformat"
                        )
                    }
                    
                    NavigationLink(destination: ThemeSettingsView()) {
                        settingsRowLabel(
                            NSLocalizedString("settings.theme.appearance", comment: ""),
                            systemImage: "paintbrush"
                        )
                    }

                    NavigationLink(destination: HighlightSortSettingsView()) {
                        settingsRowLeading(systemImage: "arrow.up.arrow.down") {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(NSLocalizedString("settings.highlight_sort.title", comment: ""))
                                    .foregroundColor(LanReadColors.ink)
                                Text(highlightSortSubtitle)
                                    .font(.caption)
                                    .foregroundColor(LanReadColors.secondary)
                            }
                        }
                    }

                    if appSettings.areAdsEnabled {
                        Toggle(isOn: $appSettings.isAIAdvanceAdNoticeEnabled) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(NSLocalizedString("settings.ai_ad_notice", comment: ""))
                                Text(NSLocalizedString("settings.ai_ad_notice.description", comment: ""))
                                    .font(.caption)
                                    .foregroundColor(LanReadColors.secondary)
                            }
                        }
                    }
                }
                .listRowBackground(LanReadColors.surface)
                
                // Data & Sync
                Section(NSLocalizedString("settings.data_and_sync", comment: "")) {
                    Button(action: { showingNotionAuth = true }) {
                        HStack(spacing: settingsRowIconSpacing) {
                            NotionWorkspaceIconView(iconValue: notionSessionManager.workspaceIcon, size: 20)
                                .frame(width: settingsRowIconWidth, alignment: .center)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(NSLocalizedString("notion.connect", comment: ""))
                                    .foregroundColor(LanReadColors.ink)
                                notionConnectionSubtitle
                            }

                            Spacer()
                            notionConnectionAccessory
                        }
                    }

                    NavigationLink(destination: PrivacyChoicesView()) {
                        settingsRowLabel(
                            NSLocalizedString("privacy.choices.title", comment: ""),
                            systemImage: "hand.raised"
                        )
                    }
                    .accessibilityIdentifier("settings.privacy.choices")

                    if !discussions.hidden.isEmpty {
                        NavigationLink {
                            HiddenDiscussionAuthorsView(preferences: discussions)
                        } label: {
                            settingsRowLabel(NSLocalizedString("discussion.hidden", comment: ""), systemImage: "person.slash")
                        }
                        .accessibilityIdentifier("settings.discussions.hidden")
                    }

                    Button(action: { showingDataManagement = true }) {
                        settingsRowLabel(
                            NSLocalizedString("settings.data_management", comment: ""),
                            systemImage: "externaldrive"
                        )
                    }
                }
                .listRowBackground(LanReadColors.surface)

                Section(NSLocalizedString("settings.ai_privacy.section", comment: "")) {
                    Button(action: {
                        Task { @MainActor in
                            aiConsentManager.presentLaunchConsentManually()
                        }
                    }) {
                        settingsRowLeading(systemImage: "shield.lefthalf.filled") {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(NSLocalizedString("settings.ai_privacy.manage_title", comment: ""))
                                    .foregroundColor(LanReadColors.ink)
                                Text(aiPermissionStatusText)
                                    .font(.caption)
                                    .foregroundColor(LanReadColors.secondary)
                            }
                        }
                    }

                    HStack(spacing: settingsRowIconSpacing) {
                        Image(systemName: "building.2")
                            .foregroundColor(LanReadColors.secondary)
                            .frame(width: settingsRowIconWidth, alignment: .center)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(NSLocalizedString("settings.ai_privacy.provider_label", comment: ""))
                            Text(aiProviderDisplayText)
                                .font(.caption)
                                .foregroundColor(LanReadColors.secondary)
                        }
                    }

                    Link(destination: URL(string: "mailto:\(GuideRights.email)?subject=LanRead%20AI%20feedback")!) {
                        settingsRowLabel(
                            NSLocalizedString("ai.feedback", comment: ""),
                            systemImage: "flag"
                        )
                    }

                    Link(destination: privacyPolicyURL) {
                        settingsRowLabel(
                            NSLocalizedString("app.privacy_policy", comment: ""),
                            systemImage: "hand.raised"
                        )
                    }
                }
                .listRowBackground(LanReadColors.surface)
                
                // Notifications
                Section(NSLocalizedString("settings.notifications", comment: "")) {
                    Toggle(isOn: $appSettings.isReadingReminderEnabled) {
                        settingsRowLabel(
                            NSLocalizedString("reading_reminder.daily", comment: ""),
                            systemImage: "bell"
                        )
                    }
                    .accessibilityIdentifier("settings.reminder.toggle")
                    
                    if appSettings.isReadingReminderEnabled {
                        HStack {
                            Text(NSLocalizedString("reading_reminder.time", comment: ""))
                            Spacer()
                            DatePicker(
                                "",
                                selection: reminderTimeBinding,
                                displayedComponents: [.hourAndMinute]
                            )
                            .labelsHidden()
                            .accessibilityIdentifier("settings.reminder.time")
                        }
                    }

                    Stepper(value: $appSettings.dailyReadingGoal, in: 10...180, step: 5) {
                        HStack {
                            Text(NSLocalizedString("settings.daily_goal", comment: ""))
                            Spacer()
                            Text("\(appSettings.dailyReadingGoal) \(NSLocalizedString("common.minutes", comment: ""))")
                                .foregroundColor(LanReadColors.secondary)
                        }
                    }
                }
                .listRowBackground(LanReadColors.surface)
                
                // About
                Section(NSLocalizedString("settings.about", comment: "")) {
                    Button(action: { showingAbout = true }) {
                        settingsRowLabel(
                            NSLocalizedString("app.about.title", comment: ""),
                            systemImage: "info.circle"
                        )
                    }
                    
                    HStack {
                        settingsRowLabel(
                            NSLocalizedString("app.version", comment: ""),
                            systemImage: "number"
                        )
                        Spacer()
                        Text(verbatim: AppUpdatePromptCoordinator.currentAppVersion())
                            .accessibilityIdentifier("settings.version")
                            .foregroundColor(LanReadColors.secondary)
                    }
                }
                .listRowBackground(LanReadColors.surface)
                
                // Support
                Section(NSLocalizedString("settings.support", comment: "")) {
                    Link(destination: URL(string: "mailto:support@isla-reader.top")!) {
                        settingsRowLabel(
                            NSLocalizedString("app.contact_us", comment: ""),
                            systemImage: "envelope"
                        )
                    }
                    
                    Link(destination: appSettings.language.privacyPolicyURL) {
                        settingsRowLabel(
                            NSLocalizedString("app.privacy_policy", comment: ""),
                            systemImage: "hand.raised"
                        )
                    }
                }
                .listRowBackground(LanReadColors.surface)
            }
            .lanReadList()
            .navigationTitle(NSLocalizedString("tab.me", comment: ""))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.large)
            #endif
            .sheet(isPresented: $showingAbout) {
                AboutView()
            }
            .sheet(isPresented: $showingDataManagement, onDismiss: refreshReadingTime) {
                DataManagementView()
            }
            .sheet(isPresented: $showingNotionAuth) {
                NotionAuthView()
            }
            .alert(item: $reminderAlert) { alert in
                Alert(
                    title: Text(alert.title),
                    message: Text(alert.message),
                    dismissButton: .default(Text(NSLocalizedString("common.done", comment: "")))
                )
            }
            .onAppear {
                refreshReadingTime()
                loadAIProviderDisclosure()
                Task {
                    let hasPermission = await ReadingReminderService.shared.refreshReminderIfNeeded(
                        isEnabled: appSettings.isReadingReminderEnabled,
                        goalMinutes: appSettings.dailyReadingGoal,
                        hour: appSettings.readingReminderHour,
                        minute: appSettings.readingReminderMinute
                    )
                    
                    if !hasPermission && appSettings.isReadingReminderEnabled {
                        await MainActor.run {
                            appSettings.isReadingReminderEnabled = false
                            reminderAlert = DataAlert(
                                title: NSLocalizedString("settings.reading_reminder", comment: ""),
                                message: NSLocalizedString("reading_reminder.permission_denied", comment: "")
                            )
                        }
                    }
                }
            }
            .onChange(of: scenePhase) { phase in
                if phase == .active { refreshReadingTime() }
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                refreshReadingTime()
            }
            .onChange(of: appSettings.isReadingReminderEnabled) { isEnabled in
                Task {
                    if isEnabled {
                        let granted = await ReadingReminderService.shared.enableDailyReminder(
                            goalMinutes: appSettings.dailyReadingGoal,
                            hour: appSettings.readingReminderHour,
                            minute: appSettings.readingReminderMinute
                        )
                        
                        if !granted {
                            await MainActor.run {
                                appSettings.isReadingReminderEnabled = false
                                reminderAlert = DataAlert(
                                    title: NSLocalizedString("settings.reading_reminder", comment: ""),
                                    message: NSLocalizedString("reading_reminder.permission_denied", comment: "")
                                )
                            }
                        }
                    } else {
                        ReadingReminderService.shared.cancelReminder()
                    }
                }
            }
            .onChange(of: appSettings.dailyReadingGoal) { newGoal in
                Task {
                    let hasPermission = await ReadingReminderService.shared.refreshReminderIfNeeded(
                        isEnabled: appSettings.isReadingReminderEnabled,
                        goalMinutes: newGoal,
                        hour: appSettings.readingReminderHour,
                        minute: appSettings.readingReminderMinute
                    )
                    
                    if !hasPermission && appSettings.isReadingReminderEnabled {
                        await MainActor.run {
                            appSettings.isReadingReminderEnabled = false
                            reminderAlert = DataAlert(
                                title: NSLocalizedString("settings.reading_reminder", comment: ""),
                                message: NSLocalizedString("reading_reminder.permission_denied", comment: "")
                            )
                        }
                    }
                }
            }
            .onChange(of: appSettings.readingReminderMinutesSinceMidnight) { _ in
                Task {
                    let hasPermission = await ReadingReminderService.shared.refreshReminderIfNeeded(
                        isEnabled: appSettings.isReadingReminderEnabled,
                        goalMinutes: appSettings.dailyReadingGoal,
                        hour: appSettings.readingReminderHour,
                        minute: appSettings.readingReminderMinute
                    )

                    if !hasPermission && appSettings.isReadingReminderEnabled {
                        await MainActor.run {
                            appSettings.isReadingReminderEnabled = false
                            reminderAlert = DataAlert(
                                title: NSLocalizedString("settings.reading_reminder", comment: ""),
                                message: NSLocalizedString("reading_reminder.permission_denied", comment: "")
                            )
                        }
                    }
                }
            }
        }
    }

    private var profileSection: some View {
        let goal = appSettings.dailyReadingGoal
        let fraction = goal > 0 ? min(1, Double(minutesReadToday) / Double(goal)) : 0
        let today = String(
            format: NSLocalizedString("progress.today.format", comment: "Minutes read today and daily goal"),
            locale: locale,
            minutesReadToday, goal
        )
        return Section {
            NavigationLink {
                ProfileSettingsView()
            } label: {
                HStack(spacing: settingsRowIconSpacing) {
                    SettingsProfileAvatarView(
                        avatarData: appSettings.profileAvatarData,
                        displayName: resolvedProfileDisplayName,
                        size: 44
                    )
                    .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(resolvedProfileDisplayName)
                            .font(.headline)
                            .foregroundStyle(LanReadColors.ink)
                            .lineLimit(2)
                        Text("settings.profile.title")
                            .font(.subheadline)
                            .foregroundStyle(LanReadColors.secondary)
                    }
                }
                .padding(.vertical, 6)
            }
            .accessibilityIdentifier("settings.profile")

            NavigationLink {
                ReadingProgressView()
            } label: {
                HStack(spacing: settingsRowIconSpacing) {
                    Gauge(value: fraction) {
                        Text("progress.daily_goal.title")
                    } currentValueLabel: {
                        Image(systemName: fraction == 1 ? "checkmark" : "chart.line.uptrend.xyaxis")
                    }
                    .gaugeStyle(.accessoryCircularCapacity)
                    .tint(fraction == 1 ? LanReadColors.success : LanReadColors.accent)
                    .scaleEffect(0.76)
                    .frame(width: 44, height: 44)
                    .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("progress.title")
                            .font(.headline)
                            .foregroundStyle(LanReadColors.ink)
                        Text(today)
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(LanReadColors.secondary)
                    }
                }
                .padding(.vertical, 6)
            }
            .accessibilityIdentifier("me.progress")
        }
        .listRowBackground(LanReadColors.surface)
    }

    private func refreshReadingTime() {
        minutesReadToday = ReadingDailyStatsStore.shared.todayReadingMinutes()
    }

    private var reminderTimeBinding: Binding<Date> {
        Binding(
            get: { appSettings.readingReminderTime },
            set: { appSettings.setReadingReminderTime($0) }
        )
    }

    private func settingsRowLabel(_ title: String, systemImage: String) -> some View {
        settingsRowLeading(systemImage: systemImage) {
            Text(title)
                .foregroundColor(LanReadColors.ink)
        }
    }

    private func settingsRowLeading<Content: View>(
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: settingsRowIconSpacing) {
            Image(systemName: systemImage)
                .foregroundColor(LanReadColors.accent)
                .frame(width: settingsRowIconWidth, alignment: .center)
            content()
        }
    }

    private var highlightSortSubtitle: String {
        let format = NSLocalizedString("settings.highlight_sort.subtitle_format", comment: "Highlight sort summary in settings")
        return String(format: format, appSettings.highlightSortMode.displayName)
    }

    private var resolvedProfileDisplayName: String {
        appSettings.resolvedProfileDisplayName(
            fallback: NSLocalizedString("settings.profile.default_display_name", comment: "")
        )
    }

    @ViewBuilder
    private var notionConnectionSubtitle: some View {
        switch notionSessionManager.connectionState {
        case .connected(let workspaceName):
            Text(workspaceName)
                .font(.caption)
                .foregroundColor(LanReadColors.secondary)
        case .connecting:
            Text(NSLocalizedString("notion.connection.connecting", comment: ""))
                .font(.caption)
                .foregroundColor(LanReadColors.secondary)
        case .disconnected:
            Text(NSLocalizedString("notion.connection.disconnected", comment: ""))
                .font(.caption)
                .foregroundColor(LanReadColors.secondary)
        case .error(let message):
            Text(message)
                .font(.caption)
                .foregroundColor(.red)
                .lineLimit(1)
        }
    }

    @ViewBuilder
    private var notionConnectionAccessory: some View {
        switch notionSessionManager.connectionState {
        case .connected:
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(LanReadColors.success)
        case .connecting:
            ProgressView()
                .controlSize(.small)
        case .error:
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(LanReadColors.warning)
        case .disconnected:
            Image(systemName: "chevron.right")
                .foregroundColor(LanReadColors.secondary)
                .font(.caption)
        }
    }

    private var privacyPolicyURL: URL {
        AppSettings.shared.language.privacyPolicyURL
    }

    private var aiPermissionStatusText: String {
        aiConsentManager.isPermissionGranted()
        ? NSLocalizedString("settings.ai_privacy.status_allowed", comment: "")
        : NSLocalizedString("settings.ai_privacy.status_not_allowed", comment: "")
    }

    private func loadAIProviderDisclosure() {
        Task {
            let descriptor = await AIConfig.currentProviderDescriptor()
            await MainActor.run {
                if descriptor.isUnknown {
                    aiProviderDisplayText = NSLocalizedString("settings.ai_privacy.provider_unknown", comment: "")
                } else {
                    aiProviderDisplayText = descriptor.displayNameWithHost + "\n" + descriptor.model
                }
            }
        }
    }
}

private struct SettingsProfileAvatarView: View {
    let avatarData: Data?
    let displayName: String
    let size: CGFloat

    var body: some View {
        Group {
            if let avatarData, let image = UIImage(data: avatarData) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    Circle()
                        .fill(LanReadColors.accent)
                    Text(initialLetter)
                        .font(.system(size: size * 0.42, weight: .semibold, design: .rounded))
                        .foregroundColor(LanReadColors.paper)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(
            Circle()
                .stroke(LanReadColors.rule, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.14), radius: 3, x: 0, y: 1)
    }

    private var initialLetter: String {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return String(trimmed.prefix(1)).uppercased().isEmpty ? "U" : String(trimmed.prefix(1)).uppercased()
    }
}

private struct DataAlert: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

struct ReadingSettingsView: View {
    @StateObject private var appSettings = AppSettings.shared
    
    var body: some View {
        List {
            Section(NSLocalizedString("settings.font.title", comment: "")) {
                HStack {
                    Text(NSLocalizedString("settings.font.size", comment: ""))
                    Spacer()
                    Picker(NSLocalizedString("settings.font.size", comment: ""), selection: $appSettings.readingFontSize) {
                        ForEach(ReadingFontSize.allCases, id: \.rawValue) { size in
                            Text(size.displayName).tag(size)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                }
                
                HStack {
                    Text(NSLocalizedString("settings.font.type", comment: ""))
                    Spacer()
                    Picker(NSLocalizedString("settings.font.type", comment: ""), selection: $appSettings.readingFont) {
                        ForEach(ReadingFont.allCases, id: \.rawValue) { font in
                            Text(font.displayName).tag(font)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                }
            }
            .listRowBackground(LanReadColors.surface)
            
            Section(NSLocalizedString("settings.typography.title", comment: "")) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(NSLocalizedString("settings.typography.line_spacing", comment: ""))
                        Spacer()
                        Text(String(format: "%.1f", appSettings.lineSpacing))
                            .foregroundColor(LanReadColors.secondary)
                    }
                    
                    Slider(
                        value: $appSettings.lineSpacing,
                        in: AppSettings.lineSpacingRange,
                        step: AppSettings.lineSpacingStep
                    )
                        .tint(LanReadColors.accent)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(NSLocalizedString("settings.typography.page_margins", comment: ""))
                        Spacer()
                        Text("\(Int(appSettings.pageMargins))pt")
                            .foregroundColor(LanReadColors.secondary)
                    }
                    
                    Slider(
                        value: $appSettings.pageMargins,
                        in: AppSettings.pageMarginsRange,
                        step: AppSettings.pageMarginsStep
                    )
                        .tint(LanReadColors.accent)
                }
            }
            .listRowBackground(LanReadColors.surface)
            
            Section(NSLocalizedString("settings.preview", comment: "")) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(NSLocalizedString("settings.sample_text.label", comment: ""))
                        .font(.headline)
                    
                    Text(NSLocalizedString("settings.sample_text.content", comment: ""))
                        .font(.system(size: appSettings.readingFontSize.fontSize))
                        .lineSpacing(appSettings.lineSpacing * 4)
                        .padding(.horizontal, appSettings.pageMargins / 2)
                        .padding(.vertical, 12)
                        .background(LanReadColors.surface)
                        .cornerRadius(8)
                }
            }
            .listRowBackground(LanReadColors.surface)
        }
        .lanReadList()
        .navigationTitle(NSLocalizedString("settings.reading_preferences", comment: ""))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

struct ThemeSettingsView: View {
    @StateObject private var appSettings = AppSettings.shared
    
    var body: some View {
        List {
            Section(NSLocalizedString("settings.theme.selection", comment: "")) {
                ForEach(AppTheme.allCases, id: \.rawValue) { theme in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(theme.displayName)
                                .font(.body)
                            
                            Text(themeDescription(theme))
                                .font(.caption)
                                .foregroundColor(LanReadColors.secondary)
                        }
                        
                        Spacer()
                        
                        if appSettings.theme == theme {
                            Image(systemName: "checkmark")
                                .foregroundColor(LanReadColors.accent)
                                .fontWeight(.semibold)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        appSettings.theme = theme
                    }
                }
            }
            .listRowBackground(LanReadColors.surface)
            
            Section(NSLocalizedString("settings.theme.preview", comment: "")) {
                VStack(spacing: 16) {
                    HStack {
                        Circle()
                            .fill(LanReadColors.ink)
                            .frame(width: 20, height: 20)
                        
                        Text(NSLocalizedString("settings.theme.primary_text_color", comment: ""))
                            .font(.body)
                        
                        Spacer()
                    }
                    
                    HStack {
                        Circle()
                            .fill(LanReadColors.secondary)
                            .frame(width: 20, height: 20)
                        
                        Text(NSLocalizedString("settings.theme.secondary_text_color", comment: ""))
                            .font(.body)
                            .foregroundColor(LanReadColors.secondary)
                        
                        Spacer()
                    }
                    
                    HStack {
                        Circle()
                            .fill(LanReadColors.accent)
                            .frame(width: 20, height: 20)
                        
                        Text(NSLocalizedString("settings.theme.accent_color", comment: ""))
                            .font(.body)
                            .foregroundColor(LanReadColors.accent)
                        
                        Spacer()
                    }
                }
                .padding()
                .background(LanReadColors.surface)
                .cornerRadius(12)
            }
            .listRowBackground(LanReadColors.surface)
        }
        .lanReadList()
        .navigationTitle(NSLocalizedString("settings.theme.appearance", comment: ""))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
    
    private func themeDescription(_ theme: AppTheme) -> String {
        switch theme {
        case .system:
            return NSLocalizedString("settings.theme.mode.follow_system", comment: "")
        case .light:
            return NSLocalizedString("settings.theme.mode.always_light", comment: "")
        case .dark:
            return NSLocalizedString("settings.theme.mode.always_dark", comment: "")
        }
    }
}

struct HighlightSortSettingsView: View {
    @StateObject private var appSettings = AppSettings.shared

    var body: some View {
        List {
            Section(
                footer: Text(NSLocalizedString("settings.highlight_sort.sync_note", comment: ""))
            ) {
                ForEach(HighlightSortMode.allCases, id: \.rawValue) { mode in
                    HStack {
                        Text(mode.displayName)
                            .foregroundColor(LanReadColors.ink)
                        Spacer()
                        if appSettings.highlightSortMode == mode {
                            Image(systemName: "checkmark")
                                .foregroundColor(LanReadColors.accent)
                                .fontWeight(.semibold)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        appSettings.highlightSortMode = mode
                    }
                }
            }
            .listRowBackground(LanReadColors.surface)
        }
        .lanReadList()
        .navigationTitle(NSLocalizedString("settings.highlight_sort.title", comment: ""))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

struct DataManagementView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingClearDataAlert = false
    @State private var showingExportView = false
    @State private var alertItem: DataAlert?
    @State private var showingImportPicker = false
    @State private var isImporting = false
    @State private var importSummary: String?
    @State private var cacheUsage: CacheUsage?
    @State private var isCalculatingCache = false
    @State private var isClearingCache = false
    @State private var isClearingAllData = false
    
    var body: some View {
        NavigationStack {
            List {
                Section(NSLocalizedString("settings.data.export_section", comment: "")) {
                    Button(action: { showingExportView = true }) {
                        Label(NSLocalizedString("settings.export.all_data_button", comment: ""), systemImage: "square.and.arrow.up")
                            .foregroundColor(LanReadColors.accent)
                    }

                    Text(NSLocalizedString("export.all_data.description", comment: ""))
                        .font(.footnote)
                        .foregroundColor(LanReadColors.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .listRowBackground(LanReadColors.surface)
                
                Section(NSLocalizedString("settings.data.import_section", comment: "")) {
                    Button(action: { showingImportPicker = true }) {
                        Label(NSLocalizedString("settings.import.reading_data", comment: ""), systemImage: "square.and.arrow.down")
                            .foregroundColor(LanReadColors.accent)
                    }
                    .disabled(isImporting)
                    
                    if let importSummary {
                        Text(importSummary)
                            .font(.footnote)
                            .foregroundColor(LanReadColors.secondary)
                    }
                    
                    if isImporting {
                        ProgressView(NSLocalizedString("import.reading_data.in_progress", comment: ""))
                    }
                }
                .listRowBackground(LanReadColors.surface)
                
                Section(NSLocalizedString("settings.storage_management", comment: "")) {
                    HStack {
                        Label(NSLocalizedString("settings.cache.size", comment: ""), systemImage: "internaldrive")
                        Spacer()
                        if isClearingCache {
                            HStack(spacing: 8) {
                                ProgressView()
                                Text(NSLocalizedString("cache.status.clearing", comment: ""))
                                    .foregroundColor(LanReadColors.secondary)
                            }
                        } else {
                            Text(cacheStatusText)
                                .foregroundColor(LanReadColors.secondary)
                        }
                    }
                    
                    Button(action: clearCache) {
                        HStack {
                            Label(NSLocalizedString("settings.cache.clear", comment: ""), systemImage: "trash")
                                .foregroundColor(LanReadColors.warning)
                            if isClearingCache {
                                Spacer()
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isClearingCache || isCalculatingCache)
                }
                .listRowBackground(LanReadColors.surface)
                
                Section(NSLocalizedString("settings.danger_zone", comment: "")) {
                    Button(action: { showingClearDataAlert = true }) {
                        HStack {
                            Label(NSLocalizedString("settings.data.clear_all", comment: ""), systemImage: "exclamationmark.triangle")
                                .foregroundColor(.red)
                            if isClearingAllData {
                                Spacer()
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isClearingAllData || isClearingCache || isCalculatingCache || isImporting)
                }
                .listRowBackground(LanReadColors.surface)
            }
            .lanReadList()
            .navigationTitle(NSLocalizedString("settings.data_management", comment: ""))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(NSLocalizedString("common.done", comment: "")) {
                        dismiss()
                    }
                }
                #else
                ToolbarItem(placement: .primaryAction) {
                    Button(NSLocalizedString("common.done", comment: "")) {
                        dismiss()
                    }
                }
                #endif
            }
            .confirmationDialog(NSLocalizedString("settings.data.clear_all", comment: ""), isPresented: $showingClearDataAlert, titleVisibility: .visible) {
                Button(NSLocalizedString("settings.data.clear_confirm", comment: ""), role: .destructive) {
                    performClearAllData()
                }
                Button(NSLocalizedString("common.cancel", comment: ""), role: .cancel) { }
            } message: {
                Text(NSLocalizedString("settings.data.clear_warning", comment: ""))
            }
            .sheet(isPresented: $showingExportView) {
                ExportDataView()
            }
            .alert(item: $alertItem) { alert in
                Alert(
                    title: Text(alert.title),
                    message: Text(alert.message),
                    dismissButton: .default(Text(NSLocalizedString("common.confirm", comment: "")))
                )
            }
            .fileImporter(isPresented: $showingImportPicker, allowedContentTypes: [.json]) { result in
                switch result {
                case .success(let url):
                    handleImport(url)
                case .failure(let error):
                    alertItem = DataAlert(
                        title: NSLocalizedString("settings.import.failed", comment: ""),
                        message: error.localizedDescription
                    )
                }
            }
            .task {
                refreshCacheUsage()
            }
        }
    }
    
    private func handleImport(_ url: URL) {
        isImporting = true
        importSummary = nil
        
        Task {
            var needsStopAccessing = false
            #if os(iOS)
            needsStopAccessing = url.startAccessingSecurityScopedResource()
            #endif
            defer {
                #if os(iOS)
                if needsStopAccessing {
                    url.stopAccessingSecurityScopedResource()
                }
                #endif
            }
            
            do {
                let result = try await DataBackupService.shared.importReadingData(from: url, context: viewContext)
                let summary = String(
                    format: NSLocalizedString("import.reading_data.result_format", comment: ""),
                    result.matchedBooks,
                    result.updatedProgress,
                    result.updatedBookmarks,
                    result.updatedHighlights,
                    result.updatedAnnotations,
                    result.skippedBooks
                )
                
                await MainActor.run {
                    importSummary = summary
                    alertItem = DataAlert(
                        title: NSLocalizedString("library.import.result.title", comment: ""),
                        message: summary
                    )
                    isImporting = false
                }
            } catch {
                await MainActor.run {
                    alertItem = DataAlert(
                        title: NSLocalizedString("settings.import.failed", comment: ""),
                        message: error.localizedDescription
                    )
                    isImporting = false
                }
            }
        }
    }
    
    private func refreshCacheUsage() {
        isCalculatingCache = true
        
        Task {
            let usage = await CacheCleanupService.shared.currentUsage(context: viewContext)
            await MainActor.run {
                cacheUsage = usage
                isCalculatingCache = false
            }
        }
    }
    
    private func clearCache() {
        guard !isClearingCache else { return }
        isClearingCache = true
        let previousBytes = cacheUsage?.totalBytes ?? 0
        
        Task {
            do {
                let usage = try await CacheCleanupService.shared.clearCaches(context: viewContext)
                let freedBytes = max(0, previousBytes - usage.totalBytes)
                let message = String(
                    format: NSLocalizedString("cache.clear.success_message", comment: ""),
                    CacheCleanupService.formattedSize(from: freedBytes)
                )
                
                await MainActor.run {
                    cacheUsage = usage
                    alertItem = DataAlert(
                        title: NSLocalizedString("settings.cache.cleared", comment: ""),
                        message: message
                    )
                    isClearingCache = false
                    isCalculatingCache = false
                }
            } catch {
                await MainActor.run {
                    alertItem = DataAlert(
                        title: NSLocalizedString("settings.cache.clear_failed", comment: ""),
                        message: error.localizedDescription
                    )
                    isClearingCache = false
                    isCalculatingCache = false
                }
            }
        }
    }
    
    private func performClearAllData() {
        guard !isClearingAllData else { return }
        isClearingAllData = true
        showingClearDataAlert = false
        
        Task {
            do {
                let result = try await DataResetService.shared.wipeAllData(context: viewContext)
                let message = String(
                    format: NSLocalizedString("data.clear.success_message", comment: ""),
                    result.removedBookCount,
                    result.formattedFreedSize
                )
                
                await MainActor.run {
                    cacheUsage = CacheUsage(cacheDirectoryBytes: 0, aiSummaryBytes: 0, skimmingSummaryBytes: 0)
                    alertItem = DataAlert(
                        title: NSLocalizedString("data.clear.success_title", comment: ""),
                        message: message
                    )
                    importSummary = nil
                    isCalculatingCache = false
                    isClearingAllData = false
                }
            } catch {
                await MainActor.run {
                    alertItem = DataAlert(
                        title: NSLocalizedString("data.clear.failure_title", comment: ""),
                        message: error.localizedDescription
                    )
                    isCalculatingCache = false
                    isClearingAllData = false
                }
            }
        }
    }
    
    private var cacheStatusText: String {
        if isClearingCache {
            return NSLocalizedString("cache.status.clearing", comment: "")
        }
        if isCalculatingCache {
            return NSLocalizedString("cache.status.calculating", comment: "")
        }
        if let usage = cacheUsage {
            return CacheCleanupService.formattedSize(from: usage.totalBytes)
        }
        return "--"
    }
}

struct ExportDataView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    @State private var isExporting = false
    @State private var exportURL: URL?
    @State private var exportAlert: DataAlert?
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()
                
                Image(systemName: "square.and.arrow.up.circle")
                    .font(.system(size: 60))
                    .foregroundColor(LanReadColors.accent)
                
                VStack(spacing: 8) {
                    Text(NSLocalizedString("settings.export.all_data_button", comment: ""))
                        .font(.title)
                        .fontWeight(.bold)
                    
                    Text(NSLocalizedString("export.all_data.description", comment: ""))
                        .font(.body)
                        .foregroundColor(LanReadColors.secondary)
                        .multilineTextAlignment(.center)
                }
                
                Text(NSLocalizedString("export.notice.without_books", comment: ""))
                    .font(.footnote)
                    .foregroundColor(LanReadColors.secondary)
                    .multilineTextAlignment(.center)
                
                if isExporting {
                    ProgressView(NSLocalizedString("export.in_progress", comment: ""))
                }
                
                if let exportURL {
                    VStack(spacing: 8) {
                        ShareLink(item: exportURL) {
                            Label(NSLocalizedString("export.share_file", comment: ""), systemImage: "square.and.arrow.up")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        
                        Text(exportURL.lastPathComponent)
                            .font(.footnote)
                            .foregroundColor(LanReadColors.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                
                Button(action: startExport) {
                    Text(NSLocalizedString("settings.export.start", comment: ""))
                        .font(.headline)
                        .foregroundColor(LanReadColors.paper)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(LanReadColors.accent)
                        .cornerRadius(12)
                }
                .disabled(isExporting)
                
                Spacer()
            }
            .padding()
            .lanReadPage()
            .navigationTitle(NSLocalizedString("settings.export.all_data_button", comment: ""))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(NSLocalizedString("common.cancel", comment: "")) {
                        dismiss()
                    }
                }
            }
            .alert(item: $exportAlert) { alert in
                Alert(
                    title: Text(alert.title),
                    message: Text(alert.message),
                    dismissButton: .default(Text(NSLocalizedString("common.confirm", comment: "")))
                )
            }
        }
    }
    
    private func startExport() {
        isExporting = true
        exportURL = nil
        
        Task {
            do {
                let url = try await DataBackupService.shared.exportAllDataExceptBooks(context: viewContext)
                
                await MainActor.run {
                    exportURL = url
                }
            } catch {
                await MainActor.run {
                    let message = error.localizedDescription
                    exportAlert = DataAlert(title: NSLocalizedString("settings.export.failed", comment: ""), message: message)
                }
            }
            
            await MainActor.run {
                isExporting = false
            }
        }
    }
}

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()
                
                // App Icon
                Image("LanReadIcon")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 100, height: 100)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(radius: 6)
                
                VStack(spacing: 8) {
                    Text(NSLocalizedString("app.name", comment: "App name"))
                        .font(.title)
                        .fontWeight(.bold)
                    
                    Text("\(NSLocalizedString("app.version", comment: "")) \(AppUpdatePromptCoordinator.currentAppVersion())")
                        .accessibilityIdentifier("about.version")
                        .font(.subheadline)
                        .foregroundColor(LanReadColors.secondary)
                }
                
                Text(NSLocalizedString("app.tagline", comment: ""))
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundColor(LanReadColors.secondary)
                    .padding(.horizontal)
                
                VStack(spacing: 16) {
                    Text(NSLocalizedString("app.copyright", comment: "App copyright"))
                        .font(.caption)
                        .foregroundColor(LanReadColors.secondary)
                    
                    Text(NSLocalizedString("app.about.subtitle", comment: ""))
                        .font(.caption)
                        .foregroundColor(LanReadColors.secondary)

                    NavigationLink("reader.speech.licenses") {
                        ReadAloudLicensesView()
                    }
                    .font(.footnote)
                    .foregroundStyle(LanReadColors.accent)
                }
                
                Spacer()
            }
            .padding()
            .lanReadPage()
            .navigationTitle(NSLocalizedString("settings.about", comment: ""))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(NSLocalizedString("common.done", comment: "")) {
                        dismiss()
                    }
                }
                #else
                ToolbarItem(placement: .primaryAction) {
                    Button(NSLocalizedString("common.done", comment: "")) {
                        dismiss()
                    }
                }
                #endif
            }
        }
    }
}

// MARK: - Notion Auth View

private struct NotionWorkspaceIconView: View {
    let iconValue: String?
    let size: CGFloat

    var body: some View {
        if let icon = normalizedIcon, icon.lowercased().hasPrefix("http"), let url = URL(string: icon) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(width: size, height: size)
                        .clipShape(RoundedRectangle(cornerRadius: size * 0.25, style: .continuous))
                default:
                    fallbackIcon
                }
            }
        } else if let icon = normalizedIcon {
            Text(icon)
                .font(.system(size: size * 0.7))
                .frame(width: size, height: size)
                .background(LanReadColors.selection)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.25, style: .continuous))
        } else {
            fallbackIcon
        }
    }

    private var normalizedIcon: String? {
        let trimmed = iconValue?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }

    private var fallbackIcon: some View {
        Image("NotionIcon")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
    }
}

struct NotionAuthView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var notionSessionManager: NotionSessionManager
    @State private var alertContext: NotionAuthAlertContext?
    @State private var parentPageOptions: [NotionParentPageOption] = []
    @State private var showingPagePicker = false
    @State private var isLoadingParentPages = false
    @State private var isCreatingDatabase = false
    @State private var selectedParentPageID: String?
    @State private var hasAutoStartedInitialization = false

    var body: some View {
        NavigationStack {
            ViewThatFits(in: .vertical) {
                authorizationContent
                ScrollView {
                    authorizationContent
                }
            }
            .lanReadPage()
            .navigationTitle(NSLocalizedString("notion.sync.title", comment: ""))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(NSLocalizedString("common.cancel", comment: "")) {
                        dismiss()
                    }
                }

                if notionSessionManager.isConnected {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button(NSLocalizedString("common.done", comment: "")) {
                            dismiss()
                        }
                        .fontWeight(.semibold)
                    }
                }
            }
            .alert(item: $alertContext) { context in
                switch context {
                case .info(let alert):
                    return Alert(
                        title: Text(alert.title),
                        message: Text(alert.message),
                        dismissButton: .default(Text(NSLocalizedString("common.confirm", comment: "")))
                    )
                case .preAuthorizationNotice:
                    return Alert(
                        title: Text(NSLocalizedString("notion.auth.preflight.title", comment: "")),
                        message: Text(NSLocalizedString("notion.auth.preflight.message", comment: "")),
                        primaryButton: .default(Text(NSLocalizedString("notion.auth.preflight.confirm", comment: "")), action: startAuthorization),
                        secondaryButton: .cancel(Text(NSLocalizedString("notion.auth.preflight.cancel", comment: "")))
                    )
                case .disconnectConfirmation:
                    return Alert(
                        title: Text(NSLocalizedString("notion.disconnect.confirm.title", comment: "")),
                        message: Text(NSLocalizedString("notion.disconnect.confirm.message", comment: "")),
                        primaryButton: .destructive(Text(NSLocalizedString("notion.connection.disconnect", comment: "")), action: disconnectNotion),
                        secondaryButton: .cancel(Text(NSLocalizedString("common.cancel", comment: "")))
                    )
                }
            }
            .onChange(of: notionSessionManager.connectionState) { state in
                switch state {
                case .error(let message):
                    alertContext = .info(DataAlert(
                        title: NSLocalizedString("notion.auth.failed", comment: ""),
                        message: message
                    ))
                case .connected:
                    triggerInitializationIfNeeded(force: true)
                case .connecting, .disconnected:
                    hasAutoStartedInitialization = false
                    showingPagePicker = false
                }
            }
            .onChange(of: notionSessionManager.isInitialized) { isInitialized in
                if isInitialized {
                    showingPagePicker = false
                }
            }
            .onAppear {
                triggerInitializationIfNeeded(force: false)
            }
            .sheet(isPresented: $showingPagePicker) {
                NotionParentPagePickerView(
                    pages: parentPageOptions,
                    isRefreshing: isLoadingParentPages,
                    isSubmitting: isCreatingDatabase,
                    selectedPageID: selectedParentPageID,
                    onRefresh: { fetchParentPages(force: true) },
                    onSelect: selectParentPage,
                    onClose: { showingPagePicker = false }
                )
                .interactiveDismissDisabled(isCreatingDatabase)
            }
        }
    }

    private var authorizationContent: some View {
        VStack(spacing: 24) {
            Spacer()

            NotionWorkspaceIconView(iconValue: notionSessionManager.workspaceIcon, size: 60)

            VStack(spacing: 8) {
                Text(NSLocalizedString("notion.connect_to", comment: ""))
                    .font(.title)
                    .fontWeight(.bold)

                Text(NSLocalizedString("notion.auth.description", comment: ""))
                    .font(.body)
                    .foregroundColor(LanReadColors.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            statusContent

            Button(action: requestAuthorizationConsent) {
                HStack {
                    Image(systemName: "key.fill")
                    Text(authorizationButtonTitle)
                }
                .font(.headline)
                .foregroundColor(LanReadColors.paper)
                .frame(maxWidth: .infinity)
                .padding()
                .background(isAuthorizationButtonDisabled ? LanReadColors.secondary : LanReadColors.accent)
                .cornerRadius(12)
            }
            .disabled(isAuthorizationButtonDisabled)
            .padding(.horizontal)

            if notionSessionManager.isConnected {
                Button(role: .destructive, action: requestDisconnectConfirmation) {
                    Text(NSLocalizedString("notion.connection.disconnect", comment: ""))
                        .font(.subheadline)
                }
            }

            // 说明文本
            VStack(spacing: 8) {
                Text(NSLocalizedString("notion.auth.privacy_notice", comment: ""))
                    .font(.footnote)
                    .foregroundColor(LanReadColors.secondary)
                    .multilineTextAlignment(.center)

                Link(destination: privacyPolicyURL) {
                    Text(NSLocalizedString("app.privacy_policy", comment: ""))
                        .font(.footnote)
                        .fontWeight(.semibold)
                }
            }
            .padding(.horizontal)

            Spacer()
        }
        .padding()
    }

    @ViewBuilder
    private var statusContent: some View {
        switch notionSessionManager.connectionState {
        case .connected(let workspaceName):
            if notionSessionManager.isInitialized {
                VStack(spacing: 12) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 50))
                        .foregroundColor(LanReadColors.success)

                    Text(NSLocalizedString("notion.init.status.completed", comment: ""))
                        .font(.headline)
                        .foregroundColor(LanReadColors.success)

                    HStack(spacing: 8) {
                        NotionWorkspaceIconView(iconValue: notionSessionManager.workspaceIcon, size: 20)
                        Text(String(format: NSLocalizedString("notion.connection.current_workspace", comment: ""), workspaceName))
                            .font(.caption)
                            .foregroundColor(LanReadColors.secondary)
                    }
                }
                .padding()
                .background(LanReadColors.success.opacity(0.1))
                .cornerRadius(12)
            } else {
                VStack(spacing: 12) {
                    if isLoadingParentPages {
                        ProgressView()
                        Text(NSLocalizedString("notion.init.loading_pages", comment: ""))
                            .font(.caption)
                            .foregroundColor(LanReadColors.secondary)
                    } else if isCreatingDatabase {
                        ProgressView()
                        Text(NSLocalizedString("notion.init.creating_database", comment: ""))
                            .font(.caption)
                            .foregroundColor(LanReadColors.secondary)
                    } else {
                        Image(systemName: "list.bullet.rectangle")
                            .font(.system(size: 24))
                            .foregroundColor(LanReadColors.accent)

                        Text(NSLocalizedString("notion.init.status.pending", comment: ""))
                            .font(.subheadline)
                            .foregroundColor(LanReadColors.secondary)
                            .multilineTextAlignment(.center)

                        Button(action: { fetchParentPages(force: true) }) {
                            Text(NSLocalizedString("notion.init.pick_page.button", comment: ""))
                                .font(.footnote)
                                .fontWeight(.semibold)
                        }
                        .buttonStyle(.borderedProminent)
                        .foregroundStyle(LanReadColors.paper)
                        .tint(LanReadColors.accent)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(LanReadColors.accent.opacity(0.08))
                .cornerRadius(12)
            }
        case .connecting:
            VStack(spacing: 12) {
                ProgressView()
                Text(NSLocalizedString("notion.connection.connecting", comment: ""))
                    .font(.caption)
                    .foregroundColor(LanReadColors.secondary)
            }
        case .error(let message):
            VStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 26))
                    .foregroundColor(LanReadColors.warning)
                Text(message)
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.red)
            }
            .padding()
            .background(LanReadColors.warning.opacity(0.1))
            .cornerRadius(12)
        case .disconnected:
            EmptyView()
        }
    }

    private var authorizationButtonTitle: String {
        switch notionSessionManager.connectionState {
        case .connected:
            return NSLocalizedString("notion.auth.reauthorize", comment: "")
        default:
            return NSLocalizedString("notion.auth.start", comment: "")
        }
    }

    private var isAuthorizationButtonDisabled: Bool {
        notionSessionManager.isConnecting || isLoadingParentPages || isCreatingDatabase
    }

    private var privacyPolicyURL: URL {
        AppSettings.shared.language.privacyPolicyURL
    }

    private func requestAuthorizationConsent() {
        guard !isAuthorizationButtonDisabled else {
            return
        }
        alertContext = .preAuthorizationNotice
    }

    private func startAuthorization() {
        hasAutoStartedInitialization = false
        parentPageOptions = []
        showingPagePicker = false
        notionSessionManager.startAuthorization()
    }

    private func requestDisconnectConfirmation() {
        alertContext = .disconnectConfirmation
    }

    private func disconnectNotion() {
        hasAutoStartedInitialization = false
        parentPageOptions = []
        selectedParentPageID = nil
        showingPagePicker = false
        notionSessionManager.disconnect()
    }

    private func triggerInitializationIfNeeded(force: Bool) {
        guard notionSessionManager.isConnected else {
            return
        }

        guard !notionSessionManager.isInitialized else {
            return
        }

        if !force && hasAutoStartedInitialization {
            return
        }

        hasAutoStartedInitialization = true
        fetchParentPages(force: force)
    }

    private func fetchParentPages(force: Bool) {
        guard notionSessionManager.isConnected else {
            return
        }

        guard !notionSessionManager.isInitialized else {
            showingPagePicker = false
            return
        }

        if isLoadingParentPages {
            return
        }

        if !force && !parentPageOptions.isEmpty {
            showingPagePicker = true
            return
        }

        isLoadingParentPages = true

        Task {
            do {
                let pages = try await notionSessionManager.fetchParentPagesForInitialization()
                await MainActor.run {
                    parentPageOptions = pages
                    showingPagePicker = true
                    isLoadingParentPages = false
                }
            } catch {
                await MainActor.run {
                    isLoadingParentPages = false
                    alertContext = .info(DataAlert(
                        title: NSLocalizedString("notion.init.error.title", comment: ""),
                        message: error.localizedDescription
                    ))
                }
            }
        }
    }

    private func selectParentPage(_ page: NotionParentPageOption) {
        guard !isCreatingDatabase else {
            return
        }

        isCreatingDatabase = true
        selectedParentPageID = page.id

        Task {
            do {
                try await notionSessionManager.initializeLibraryDatabase(parentPageID: page.id)
                await MainActor.run {
                    isCreatingDatabase = false
                    selectedParentPageID = nil
                    showingPagePicker = false
                }
            } catch let error as NotionInitializationError {
                await MainActor.run {
                    isCreatingDatabase = false
                    selectedParentPageID = nil

                    if error == .permissionDenied {
                        alertContext = .info(DataAlert(
                            title: NSLocalizedString("notion.init.error.permission_denied", comment: ""),
                            message: NSLocalizedString("notion.init.error.permission_denied.detail", comment: "")
                        ))
                    } else {
                        alertContext = .info(DataAlert(
                            title: NSLocalizedString("notion.init.error.title", comment: ""),
                            message: error.localizedDescription
                        ))
                    }

                    showingPagePicker = true
                }
            } catch {
                await MainActor.run {
                    isCreatingDatabase = false
                    selectedParentPageID = nil
                    alertContext = .info(DataAlert(
                        title: NSLocalizedString("notion.init.error.title", comment: ""),
                        message: error.localizedDescription
                    ))
                    showingPagePicker = true
                }
            }
        }
    }
}

private enum NotionAuthAlertContext: Identifiable {
    case info(DataAlert)
    case preAuthorizationNotice
    case disconnectConfirmation

    var id: String {
        switch self {
        case .info(let alert):
            return "info-\(alert.id.uuidString)"
        case .preAuthorizationNotice:
            return "pre-authorization-notice"
        case .disconnectConfirmation:
            return "disconnect-confirmation"
        }
    }
}

private struct NotionParentPagePickerView: View {
    let pages: [NotionParentPageOption]
    let isRefreshing: Bool
    let isSubmitting: Bool
    let selectedPageID: String?
    let onRefresh: () -> Void
    let onSelect: (NotionParentPageOption) -> Void
    let onClose: () -> Void

    var body: some View {
        NavigationStack {
            Group {
                if isRefreshing && pages.isEmpty {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text(NSLocalizedString("notion.init.loading_pages", comment: ""))
                            .font(.caption)
                            .foregroundColor(LanReadColors.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if pages.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "tray")
                            .font(.system(size: 26))
                            .foregroundColor(LanReadColors.secondary)
                        Text(NSLocalizedString("notion.init.page.empty", comment: ""))
                            .font(.footnote)
                            .foregroundColor(LanReadColors.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(pages) { page in
                        Button(action: { onSelect(page) }) {
                            HStack(spacing: 10) {
                                NotionWorkspaceIconView(iconValue: page.icon, size: 24)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(page.title)
                                        .foregroundColor(LanReadColors.ink)
                                        .lineLimit(1)
                                    if let subtitle = page.subtitle, !subtitle.isEmpty {
                                        Text(subtitle)
                                            .font(.caption2)
                                            .foregroundColor(LanReadColors.secondary)
                                            .lineLimit(1)
                                    }
                                }
                                Spacer()
                                if isSubmitting && selectedPageID == page.id {
                                    ProgressView()
                                } else {
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundColor(LanReadColors.secondary)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .disabled(isSubmitting)
                        .listRowBackground(LanReadColors.surface)
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .lanReadPage()
            .navigationTitle(NSLocalizedString("notion.init.pick_page.title", comment: ""))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(NSLocalizedString("common.cancel", comment: "")) {
                        onClose()
                    }
                    .disabled(isSubmitting)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(NSLocalizedString("notion.common.refresh", comment: "")) {
                        onRefresh()
                    }
                    .disabled(isRefreshing || isSubmitting)
                }
            }
            .safeAreaInset(edge: .top) {
                Text(NSLocalizedString("notion.init.pick_page.description", comment: ""))
                    .font(.footnote)
                    .foregroundColor(LanReadColors.secondary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    .padding(.top, 4)
            }
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(NotionSessionManager.shared)
}

private struct HiddenDiscussionAuthorsView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var preferences: DiscussionPreferences

    var body: some View {
        List(preferences.hidden.sorted(), id: \.self) { author in
            HStack {
                Text(verbatim: author)
                Spacer()
                Button("discussion.restore") {
                    preferences.show(author)
                    if preferences.hidden.isEmpty { dismiss() }
                }
            }
        }
        .navigationTitle("discussion.hidden")
    }
}

//
//  SkimmingModeView.swift
//  LanRead
//
//  Created by AI Assistant on 2025/1/22.
//

import SwiftUI
import CoreData

struct SkimmingModeView: View {
    let book: Book
    let isActive: Bool
    private let startingChapterIndex: Int?
    let onClose: (() -> Void)?
    
    @StateObject private var appSettings = AppSettings.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var chapters: [SkimmingChapterMetadata] = []
    @State private var guideWorkID: String?
    @State private var isLoadingChapters = true
    @State private var loadError: String?
    @State private var currentChapterIndex = 0
    @State private var chapterSummaries: [Int: SkimmingChapterSummary] = [:]
    @State private var loadingChapterIndices: Set<Int> = []
    @State private var chapterErrors: [Int: String] = [:]
    @State private var showingTOC = false
    @State private var navigationPath = NavigationPath()
    @State private var skimmingAIRequestCount = 0
    @State private var forwardChapterSwipeCount = 0
    @State private var interstitialPresentedCount = 0
    @State private var adNoticeMessage: String?
    @State private var adNoticeDismissTask: Task<Void, Never>?
    @State private var pendingInterstitialBeforeNextChapter = false
    @State private var pendingInterstitialTargetChapterIndex: Int?
    @State private var thirdNoticeShownTriggerCounts: Set<Int> = []
    @State private var lastChapterLoadingNoticeAt: Date?
    @State private var loadingSwipeOffset: CGFloat = 0
    @State private var didShowLoadingNoticeInCurrentDrag = false
    @State private var didNavigateBackwardInCurrentDrag = false
    @State private var readingStartTime: Date?
    @State private var isActivelyReading = false
    @State private var readingHeartbeatTask: Task<Void, Never>?
    @State private var lastPublishedLiveActivityMinute: Int = -1
    @State private var lastReportedSkimmingChapterIndex: Int?
    
    private let service = SkimmingModeService.shared
    private let preloadAheadChapterCount = 3
    private let chapterLoadingNoticeCooldown: TimeInterval = 1.5
    private let readingHeartbeatIntervalNanoseconds: UInt64 = 15_000_000_000
    
    private enum NavigationTarget: Hashable {
        case startFromChapter(BookmarkLocation)
        case resume
        case publishedOverview
    }

    init(
        book: Book,
        isActive: Bool = true,
        startingChapterIndex: Int? = nil,
        onClose: (() -> Void)? = nil
    ) {
        self.book = book
        self.isActive = isActive
        self.startingChapterIndex = startingChapterIndex
        self.onClose = onClose
    }
    
    var body: some View {
        NavigationStack(path: $navigationPath) {
            ZStack {
                if isLoadingChapters {
                    ProgressView(NSLocalizedString("skimming.loading_chapters", comment: ""))
                        .progressViewStyle(CircularProgressViewStyle(tint: LanReadColors.accent))
                } else if let loadError {
                    errorView(loadError, retry: loadChapters)
                } else {
                    contentView
                }
            }
            .lanReadPage()
            .preferredColorScheme(appSettings.theme.colorScheme)
            .onAppear {
                restoreAdProgressState()
                loadChapters()
                if isActive {
                    activateSkimmingMode()
                }
            }
            .onDisappear {
                deactivateSkimmingMode()
                adNoticeDismissTask?.cancel()
            }
            .onChange(of: isActive) { active in
                if active {
                    activateSkimmingMode()
                } else {
                    deactivateSkimmingMode()
                }
            }
            .onChange(of: scenePhase) { newPhase in
                handleScenePhaseChange(newPhase)
            }
            .onChange(of: appSettings.adsEnabled(for: book)) { enabled in
                if enabled {
                    restoreAdProgressState()
                    return
                }
                pendingInterstitialBeforeNextChapter = false
                pendingInterstitialTargetChapterIndex = nil
                dismissAdvanceNotice()
            }
            .overlay(alignment: .top) {
                if let adNoticeMessage {
                    adNoticeBanner(adNoticeMessage, onClose: dismissAdvanceNotice)
                        .padding(.top, 10)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .sheet(isPresented: $showingTOC) {
                SkimmingTableOfContentsView(
                    chapters: chapters,
                    currentChapterIndex: chapterSelectionBinding,
                    summaries: chapterSummaries
                )
            }
            .navigationBarHidden(true)
            .navigationDestination(for: NavigationTarget.self) { destination in
                switch destination {
                case .startFromChapter(let location):
                    ReaderView(book: book, initialLocation: location)
                        .navigationBarHidden(true)
                case .publishedOverview:
                    AISummaryView(book: book, onOpenSkimmingMode: { navigationPath.removeLast() })
                        .navigationTitle(book.displayTitle)
                        .navigationBarTitleDisplayMode(.inline)
                case .resume:
                    ReaderView(book: book)
                        .navigationBarHidden(true)
                }
            }
        }
        .achievementCelebrationHost(priority: 20)
        .task(id: book.checksum) {
            guard book.fileFormat == PublishedReadingGuide.fileFormat,
                  let file = BookFileLocator.resolveFileURL(from: book.filePath)?.url else { return }
            let workID = try? await RecommendationCatalog.savedWorkID(from: file)
            if !Task.isCancelled { guideWorkID = workID }
        }
    }
    
    private var contentView: some View {
        VStack(spacing: 0) {
            topControlsBar
            
            if chapters.isEmpty {
                emptyChaptersView
            } else {
                chapterPager
            }
            
            bottomProgress
        }
        .padding(.top, 8)
        .padding(.horizontal)
    }
    
    private var topControlsBar: some View {
        HStack {
            Button(action: closeSkimmingMode) {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .foregroundColor(LanReadColors.secondary)
            }
            .accessibilityLabel(Text("common.close"))
            .accessibilityIdentifier("skimming.close")
            
            Spacer()
            
            if book.fileFormat == PublishedReadingGuide.fileFormat {
                Button { navigationPath.append(NavigationTarget.publishedOverview) } label: {
                    Label("recommendations.overview", systemImage: "text.alignleft")
                        .font(.subheadline)
                        .foregroundStyle(LanReadColors.accent)
                }
            }
            Button(action: { showingTOC = true }) {
                Label(NSLocalizedString("reader.toc.title", comment: ""), systemImage: "list.bullet")
                    .labelStyle(.iconOnly)
                    .font(.title3)
                    .foregroundColor(LanReadColors.secondary)
            }
        }
        .padding(.bottom, 6)
    }
    
    private var chapterPager: some View {
        TabView(selection: chapterSelectionBinding) {
            ForEach(chapters.indices, id: \.self) { index in
                SkimmingChapterPage(
                    chapter: chapters[index],
                    copy: BooklistCopy(language: appSettings.language),
                    rights: guideRights(at: index),
                    summary: chapterSummaries[index],
                    isLoading: loadingChapterIndices.contains(index),
                    error: chapterErrors[index],
                    onRequestSummary: { requestSummary(for: index) },
                    onStartFullReading: { openReader(at: index) }
                )
                .padding(.top, 6)
                .padding(.bottom, 20)
                .tag(index)
            }
        }
        .offset(x: loadingSwipeOffset)
        .background(
            SkimmingPagerSwipeLockConfigurator(isLocked: isCurrentChapterLoading)
        )
        .overlay {
            if isCurrentChapterLoading {
                Color.clear
                    .contentShape(Rectangle())
                    .highPriorityGesture(
                        DragGesture(minimumDistance: 8)
                            .onChanged { value in
                                guard abs(value.translation.width) > abs(value.translation.height) else { return }

                                if value.translation.width > 56,
                                   !didNavigateBackwardInCurrentDrag {
                                    didNavigateBackwardInCurrentDrag = true
                                    loadingSwipeOffset = 0
                                    navigateToPreviousChapterFromLoadingDrag()
                                    return
                                }

                                let dampedOffset = max(-36, min(36, value.translation.width * 0.28))
                                loadingSwipeOffset = dampedOffset

                                if abs(value.translation.width) > 20,
                                   value.translation.width < 0,
                                   !didShowLoadingNoticeInCurrentDrag {
                                    didShowLoadingNoticeInCurrentDrag = true
                                    maybeShowChapterLoadingNotice()
                                }
                            }
                            .onEnded { _ in
                                didShowLoadingNoticeInCurrentDrag = false
                                didNavigateBackwardInCurrentDrag = false
                                withAnimation(.interpolatingSpring(stiffness: 360, damping: 28)) {
                                    loadingSwipeOffset = 0
                                }
                            }
                    )
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .onChange(of: currentChapterIndex) { newValue in
            guard isActive else { return }
            guard chapters.indices.contains(newValue) else { return }
            activateCurrentChapterIfReady()
            attemptPendingInterstitialAfterChapterSettled(reason: "chapter_index_changed")
        }
        .onChange(of: isCurrentChapterLoading) { newValue in
            if !newValue {
                didShowLoadingNoticeInCurrentDrag = false
                didNavigateBackwardInCurrentDrag = false
                withAnimation(.easeOut(duration: 0.16)) {
                    loadingSwipeOffset = 0
                }
                attemptPendingInterstitialAfterChapterSettled(reason: "chapter_loading_finished")
            }
        }
    }
    
    private func guideRights(at index: Int) -> GuideRights? {
        guard book.fileFormat == PublishedReadingGuide.fileFormat else { return nil }
        return GuideRights(copy: BooklistCopy(language: appSettings.language),
                           title: book.displayTitle, author: book.author,
                           workID: guideWorkID ?? FreeGuidePolicy.workID(for: book), language: book.language,
                           read: String(index + 1), chapterTitle: chapters[index].title, summary: book.aiSummary)
    }

    private var bottomProgress: some View {
        VStack(spacing: 8) {
            HStack {
                Text("\(currentChapterIndex + 1)/\(max(chapters.count, 1))")
                    .font(.caption)
                    .foregroundColor(LanReadColors.secondary)
                Spacer()
                Button(action: resumeFullReading) {
                    Label(NSLocalizedString("skimming.switch_to_full", comment: ""), systemImage: "book.closed")
                        .font(.caption)
                        .foregroundColor(LanReadColors.ink)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(LanReadColors.selection)
                        .cornerRadius(20)
                }
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(LanReadColors.selection)
                        .frame(height: 4)
                    Capsule()
                        .fill(LanReadColors.accent)
                        .frame(width: geometry.size.width * progressRatio, height: 4)
                }
            }
            .frame(height: 6)
        }
        .padding(.bottom, 16)
    }
    
    private var progressRatio: CGFloat {
        guard !chapters.isEmpty else { return 0 }
        return CGFloat(currentChapterIndex + 1) / CGFloat(chapters.count)
    }

    private var chapterSelectionBinding: Binding<Int> {
        Binding(
            get: { currentChapterIndex },
            set: { newValue in
                guard chapters.indices.contains(newValue) else { return }
                guard newValue != currentChapterIndex else { return }

                let previousChapterIndex = currentChapterIndex
                if newValue > previousChapterIndex {
                    guard !shouldBlockForwardNavigation(from: previousChapterIndex) else {
                        preloadSummaries(from: previousChapterIndex)
                        maybeShowChapterLoadingNotice()
                        return
                    }
                    incrementForwardChapterSwipeCountAndPrepareAdIfNeeded(for: previousChapterIndex)
                    if pendingInterstitialBeforeNextChapter {
                        pendingInterstitialTargetChapterIndex = newValue
                    }
                }
                currentChapterIndex = newValue
            }
        )
    }
    
    private func openReader(at index: Int) {
        guard chapters.indices.contains(index) else { return }
        let chapter = chapters[index]
        DebugLogger.info(
            "SkimmingModeView: 跳转全文阅读，skimmingIndex=\(index), readerChapterIndex=\(chapter.readerChapterIndex), fragment=\(chapter.sourceFragment ?? "nil")"
        )
        let location = BookmarkLocation(
            chapterIndex: chapter.readerChapterIndex,
            pageIndex: 0,
            chapterTitle: chapter.title,
            tocFragment: chapter.sourceFragment
        )
        navigationPath.append(NavigationTarget.startFromChapter(location))
    }
    
    private func resumeFullReading() {
        navigationPath.append(NavigationTarget.resume)
    }
    
    private func initialChapterIndex(for totalCount: Int) -> Int {
        guard totalCount > 0 else { return 0 }
        let storedIndex = startingChapterIndex ?? service.lastVisitedChapterIndex(for: book) ?? 0
        return min(max(storedIndex, 0), totalCount - 1)
    }
    
    private var emptyChaptersView: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 44))
                .foregroundColor(LanReadColors.secondary)
            Text(NSLocalizedString("skimming.no_chapters", comment: ""))
                .foregroundColor(LanReadColors.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func loadChapters() {
        isLoadingChapters = true
        loadError = nil
        Task {
            do {
                let metadata = try service.chapters(from: book)
                await MainActor.run {
                    self.chapters = metadata
                    self.isLoadingChapters = false
                    let restoredIndex = self.initialChapterIndex(for: metadata.count)
                    self.currentChapterIndex = restoredIndex
                    // 从缓存中恢复已生成的摘要
                    self.restoreCachedSummaries()
                    if self.isActive {
                        self.activateCurrentChapterIfReady()
                    }
                }
            } catch {
                await MainActor.run {
                    self.isLoadingChapters = false
                    self.loadError = error.localizedDescription
                }
            }
        }
    }

    private func reportSkimmingChapterOpenMetric(for index: Int) {
        guard chapters.indices.contains(index) else { return }
        guard lastReportedSkimmingChapterIndex != index else { return }
        UsageMetricsReporter.shared.record(
            interface: UsageMetricsInterface.readerSkimmingChapterOpen,
            statusCode: 200,
            latencyMs: 0,
            requestBytes: 0,
            retryCount: 0,
            source: .reader
        )
        lastReportedSkimmingChapterIndex = index
    }
    
    private func restoreCachedSummaries() {
        if book.fileFormat == PublishedReadingGuide.fileFormat {
            chapterSummaries = service.publishedSummaries(for: book)
            return
        }
        for (index, chapter) in chapters.enumerated() {
            if let cachedSummary = service.cachedSummary(for: book, chapter: chapter) {
                chapterSummaries[index] = cachedSummary
            }
        }
    }
    
    @MainActor
    private func requestSummary(for index: Int) {
        guard chapters.indices.contains(index) else { return }
        if chapterSummaries[index] != nil || loadingChapterIndices.contains(index) {
            return
        }
        if book.fileFormat != PublishedReadingGuide.fileFormat,
           let reason = AIConsentManager.shared.accessError {
            chapterErrors[index] = reason.localizedDescription
            return
        }
        loadingChapterIndices.insert(index)
        chapterErrors[index] = nil
        let chapter = chapters[index]
        Task {
            do {
                let summary = try await service.generateSkimmingSummary(for: book, chapter: chapter)
                await MainActor.run {
                    self.chapterSummaries[index] = summary
                    self.loadingChapterIndices.remove(index)
                    if isActive && currentChapterIndex == index {
                        startReadingVisibleChapter()
                    }
                    incrementSkimmingUsageAndPrepareAdIfNeeded(for: index)
                }
            } catch {
                await MainActor.run {
                    self.loadingChapterIndices.remove(index)
                    self.chapterErrors[index] = error.localizedDescription
                }
            }
        }
    }

    @MainActor
    private func preloadSummaries(from index: Int) {
        guard chapters.indices.contains(index) else { return }
        let upperBound = min(chapters.count - 1, index + preloadAheadChapterCount)
        for chapterIndex in index...upperBound {
            requestSummary(for: chapterIndex)
        }
    }

    private func shouldBlockForwardNavigation(from index: Int) -> Bool {
        guard chapters.indices.contains(index) else { return false }
        guard chapterSummaries[index] == nil else { return false }
        return loadingChapterIndices.contains(index)
    }

    private func shouldPromptWaitForCurrentChapter(at index: Int) -> Bool {
        guard chapters.indices.contains(index) else { return false }
        guard chapterSummaries[index] == nil else { return false }
        return loadingChapterIndices.contains(index)
    }

    private var isCurrentChapterLoading: Bool {
        shouldPromptWaitForCurrentChapter(at: currentChapterIndex)
    }

    @MainActor
    private func maybeShowChapterLoadingNotice() {
        let now = Date()
        if let lastShown = lastChapterLoadingNoticeAt,
           now.timeIntervalSince(lastShown) < chapterLoadingNoticeCooldown {
            return
        }
        lastChapterLoadingNoticeAt = now
        showAdvanceNotice(NSLocalizedString("skimming.wait_for_chapter_loading", comment: ""))
    }

    @MainActor
    private func navigateToPreviousChapterFromLoadingDrag() {
        guard currentChapterIndex > 0 else { return }
        withAnimation(.easeOut(duration: 0.22)) {
            currentChapterIndex -= 1
        }
    }
    
    private func errorView(_ message: String, retry: @escaping () -> Void) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 44))
                .foregroundColor(LanReadColors.accent)
            Text(message)
                .multilineTextAlignment(.center)
                .foregroundColor(LanReadColors.ink)
            Button(action: retry) {
                Text(NSLocalizedString("skimming.retry", comment: ""))
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(LanReadColors.selection)
                    .cornerRadius(12)
            }
        }
        .padding()
    }
    
    @MainActor
    private func incrementSkimmingUsageAndPrepareAdIfNeeded(for chapterIndex: Int) {
        guard appSettings.adsEnabled(for: book) else { return }
        skimmingAIRequestCount += 1
        DebugLogger.info("SkimmingModeView: 略读AI调用计数 = \(skimmingAIRequestCount)")
        persistAdProgressState()
        updateInterstitialReadinessIfNeeded(for: chapterIndex)
    }

    @MainActor
    private func incrementForwardChapterSwipeCountAndPrepareAdIfNeeded(for chapterIndex: Int) {
        guard appSettings.adsEnabled(for: book) else { return }
        forwardChapterSwipeCount += 1
        DebugLogger.info("SkimmingModeView: 前进滑动章节计数 = \(forwardChapterSwipeCount)")
        persistAdProgressState()
        updateInterstitialReadinessIfNeeded(for: chapterIndex)
    }

    @MainActor
    private func updateInterstitialReadinessIfNeeded(for chapterIndex: Int) {
        guard appSettings.adsEnabled(for: book) else {
            pendingInterstitialBeforeNextChapter = false
            return
        }
        let completedTriggerCount = min(skimmingAIRequestCount / 3, forwardChapterSwipeCount / 3)
        guard completedTriggerCount > interstitialPresentedCount else { return }
        pendingInterstitialBeforeNextChapter = true
        ReadingInterstitialManager.shared.loadAd()
        DebugLogger.info(
            "SkimmingModeView: 满足插屏阈值，准备在下一次进入新章节前展示。AI计数=\(skimmingAIRequestCount), 滑动计数=\(forwardChapterSwipeCount), 已展示=\(interstitialPresentedCount)"
        )
        maybeShowThirdAdvanceNotice(forTriggerCount: completedTriggerCount)
    }

    @MainActor
    private func attemptPendingInterstitialAfterChapterSettled(reason: String) {
        guard appSettings.adsEnabled(for: book) else {
            pendingInterstitialBeforeNextChapter = false
            pendingInterstitialTargetChapterIndex = nil
            return
        }
        guard pendingInterstitialBeforeNextChapter else { return }
        guard pendingInterstitialTargetChapterIndex == currentChapterIndex else { return }
        guard !isCurrentChapterLoading else { return }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 260_000_000)
            guard isActivelyReading, isActive, navigationPath.isEmpty,
                  appSettings.adsEnabled(for: book) else { return }
            guard pendingInterstitialBeforeNextChapter else { return }
            guard pendingInterstitialTargetChapterIndex == currentChapterIndex else { return }
            guard !isCurrentChapterLoading else { return }

            let result = ReadingInterstitialManager.shared.presentFromTopControllerIfAvailable()
            switch result {
            case .presented:
                pendingInterstitialBeforeNextChapter = false
                pendingInterstitialTargetChapterIndex = nil
                interstitialPresentedCount += 1
                persistAdProgressState()
                DebugLogger.info("SkimmingModeView: 已在章节切换完成后展示插屏广告 (reason=\(reason))")
                updateInterstitialReadinessIfNeeded(for: currentChapterIndex)
            case .skippedNotReady:
                pendingInterstitialTargetChapterIndex = nil
                DebugLogger.info("SkimmingModeView: 章节切换完成后广告未就绪，已跳过本次展示 (reason=\(reason))")
            case .skippedNoTopViewController:
                pendingInterstitialTargetChapterIndex = nil
                DebugLogger.warning("SkimmingModeView: 章节切换完成后未找到可展示广告的控制器，已跳过 (reason=\(reason))")
            }
        }
    }

    @MainActor
    private func maybeShowThirdAdvanceNotice(forTriggerCount triggerCount: Int) {
        guard !thirdNoticeShownTriggerCounts.contains(triggerCount) else { return }
        thirdNoticeShownTriggerCounts.insert(triggerCount)
        persistAdProgressState()

        let availability = ReadingInterstitialManager.shared.availabilityStatus()
        switch availability {
        case .ready:
            showAdvanceNoticeIfEnabled("skimming.ad_notice.third_ready")
        case .loading, .notReady:
            showAdvanceNoticeIfEnabled("skimming.ad_notice.third_maybe")
        }
    }

    @MainActor
    private func showAdvanceNoticeIfEnabled(_ key: String) {
        guard appSettings.adsEnabled(for: book), appSettings.shouldShowAIAdvanceAdNotice else { return }
        showAdvanceNotice(NSLocalizedString(key, comment: ""))
    }

    @MainActor
    private func showAdvanceNotice(_ message: String) {
        let trimmedMessage = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedMessage.isEmpty else { return }
        if adNoticeMessage == trimmedMessage, adNoticeDismissTask != nil {
            return
        }

        adNoticeDismissTask?.cancel()
        withAnimation(.easeInOut(duration: 0.2)) {
            adNoticeMessage = trimmedMessage
        }

        adNoticeDismissTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 5_400_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.2)) {
                adNoticeMessage = nil
            }
            adNoticeDismissTask = nil
        }
    }

    @MainActor
    private func dismissAdvanceNotice() {
        adNoticeDismissTask?.cancel()
        adNoticeDismissTask = nil
        withAnimation(.easeInOut(duration: 0.2)) {
            adNoticeMessage = nil
        }
    }

    private func adNoticeBanner(_ message: String, onClose: @escaping () -> Void) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(message)
                .font(.footnote.weight(.medium))
                .foregroundColor(LanReadColors.ink)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .layoutPriority(1)

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundColor(LanReadColors.secondary)
                    .frame(width: 22, height: 22)
                    .background(LanReadColors.selection)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(NSLocalizedString("common.close", comment: "")))
        }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LanReadColors.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(LanReadColors.rule, lineWidth: 1)
            )
            .padding(.horizontal, 16)
    }

    @MainActor
    private func restoreAdProgressState() {
        guard appSettings.adsEnabled(for: book) else { return }
        let adProgress = service.adProgress(for: book)
        skimmingAIRequestCount = adProgress.skimmingAIRequestCount
        forwardChapterSwipeCount = adProgress.forwardChapterSwipeCount
        interstitialPresentedCount = adProgress.interstitialPresentedCount
        thirdNoticeShownTriggerCounts = Set(adProgress.thirdNoticeShownTriggerCounts)

        DebugLogger.info(
            "SkimmingModeView: 已恢复广告计数。AI计数=\(skimmingAIRequestCount), 滑动计数=\(forwardChapterSwipeCount), 已展示=\(interstitialPresentedCount)"
        )
        updateInterstitialReadinessIfNeeded(for: currentChapterIndex)
    }

    @MainActor
    private func persistAdProgressState() {
        guard appSettings.adsEnabled(for: book) else { return }
        let adProgress = SkimmingAdProgress(
            skimmingAIRequestCount: skimmingAIRequestCount,
            forwardChapterSwipeCount: forwardChapterSwipeCount,
            interstitialPresentedCount: interstitialPresentedCount,
            thirdNoticeShownTriggerCounts: Array(thirdNoticeShownTriggerCounts)
        )
        service.storeAdProgress(adProgress, for: book)
    }

    // MARK: - Reading Time Tracking

    private func startReadingSession() {
        readingStartTime = Date()
        isActivelyReading = true
        syncLiveActivityReadingProgressIfNeeded(reason: "skimming.startReadingSession")

        if let libraryItem = book.libraryItem,
           (libraryItem.status == .wantToRead || libraryItem.status == .paused) {
            libraryItem.status = .reading
            libraryItem.lastAccessedAt = Date()

            do {
                try viewContext.save()
                DebugLogger.info("SkimmingModeView: Updated status to 'reading'")
            } catch {
                DebugLogger.error("SkimmingModeView: Failed to update reading status: \(error)")
            }
        }
    }

    private func endReadingSession() {
        updateReadingTime()
        readingStartTime = nil
        isActivelyReading = false
        syncLiveActivityReadingProgressIfNeeded(reason: "skimming.endReadingSession")
    }

    private func pauseReadingSession() {
        updateReadingTime()
        readingStartTime = nil
        isActivelyReading = false
        syncLiveActivityReadingProgressIfNeeded(reason: "skimming.pauseReadingSession")
    }

    private func updateReadingTime(resetStartTime: Bool = false) {
        guard let startTime = readingStartTime, isActivelyReading else { return }

        let now = Date()
        let timeElapsed = now.timeIntervalSince(startTime)
        guard timeElapsed > 1 else { return }

        let elapsedSeconds = Int(timeElapsed.rounded(.down))
        guard elapsedSeconds > 0 else { return }

        let progress = readingProgress(for: now)
        progress.recordReadingTime(elapsedSeconds, endingAt: now, mode: .skimming)

        if let libraryItem = book.libraryItem {
            libraryItem.lastAccessedAt = now
        }

        do {
            try viewContext.save()
            ReadingDailyStatsStore.shared.addReadingSeconds(elapsedSeconds, endingAt: now)
            syncLiveActivityReadingProgressIfNeeded(reason: "skimming.updateReadingTime")
        } catch {
            DebugLogger.error("SkimmingModeView: Failed to save reading time: \(error)")
        }

        if resetStartTime {
            readingStartTime = now
        }
    }

    private func readingProgress(for now: Date) -> ReadingProgress {
        if let existingProgress = book.readingProgress {
            return existingProgress
        }

        let progress = ReadingProgress(context: viewContext)
        progress.id = UUID()
        progress.currentPage = 0
        progress.currentChapter =
            chapters.indices.contains(currentChapterIndex) ? chapters[currentChapterIndex].title : nil
        progress.currentPosition = nil
        progress.progressPercentage = 0
        progress.lastReadAt = now
        progress.totalReadingTime = 0
        progress.detailedReadingTime = 0
        progress.skimmingReadingTime = 0
        progress.createdAt = now
        progress.updatedAt = now
        progress.book = book
        book.readingProgress = progress
        return progress
    }

    private func handleScenePhaseChange(_ phase: ScenePhase) {
        guard isActive else { return }
        switch phase {
        case .active:
            if !isActivelyReading && chapterSummaries[currentChapterIndex] != nil {
                startReadingVisibleChapter()
            }
        case .inactive, .background:
            if isActivelyReading {
                pauseReadingSession()
            }
        @unknown default:
            break
        }
    }

    private func startReadingHeartbeat() {
        readingHeartbeatTask?.cancel()
        readingHeartbeatTask = Task { @MainActor in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(nanoseconds: readingHeartbeatIntervalNanoseconds)
                } catch {
                    return
                }
                guard isActivelyReading else { continue }
                updateReadingTime(resetStartTime: true)
            }
        }
    }

    private func stopReadingHeartbeat() {
        readingHeartbeatTask?.cancel()
        readingHeartbeatTask = nil
    }

    private func closeSkimmingMode() {
        if let onClose {
            onClose()
        } else {
            dismiss()
        }
    }

    private func activateSkimmingMode() {
        activateCurrentChapterIfReady()
        syncLiveActivityReadingProgressIfNeeded(reason: "skimming.activate")
        if appSettings.adsEnabled(for: book) {
            ReadingInterstitialManager.shared.loadAd()
        }
    }

    private func deactivateSkimmingMode() {
        stopReadingHeartbeat()
        if isActivelyReading || readingStartTime != nil {
            endReadingSession()
        }
    }

    @MainActor
    private func activateCurrentChapterIfReady() {
        guard chapters.indices.contains(currentChapterIndex) else { return }
        if chapterSummaries[currentChapterIndex] != nil {
            startReadingVisibleChapter()
        } else if isActivelyReading {
            stopReadingHeartbeat()
            pauseReadingSession()
        }
        preloadSummaries(from: currentChapterIndex)
    }

    @MainActor
    private func startReadingVisibleChapter() {
        guard isActive, scenePhase == .active, chapterSummaries[currentChapterIndex] != nil else { return }
        if !isActivelyReading {
            startReadingSession()
            startReadingHeartbeat()
        }
        service.storeLastVisitedChapterIndex(currentChapterIndex, for: book)
        reportSkimmingChapterOpenMetric(for: currentChapterIndex)
    }

    private func syncLiveActivityReadingProgressIfNeeded(reason: String) {
        let minutesReadToday = currentLiveActivityMinutesReadToday()
        guard minutesReadToday != lastPublishedLiveActivityMinute else {
            return
        }
        lastPublishedLiveActivityMinute = minutesReadToday
        DebugLogger.info(
            "[LiveActivityFlow] Syncing Live Activity reading progress from SkimmingModeView. " +
            "reason=\(reason), minutesReadToday=\(minutesReadToday), goalMinutes=\(appSettings.dailyReadingGoal)"
        )
        Task {
            await ReadingLiveActivityManager.shared.updateIfNeeded(
                goalMinutes: appSettings.dailyReadingGoal,
                minutesReadToday: minutesReadToday,
                deepLink: ReadingReminderConstants.defaultDeepLink
            )
        }
    }

    private func currentLiveActivityMinutesReadToday() -> Int {
        var totalSeconds = ReadingDailyStatsStore.shared.todayReadingSeconds()
        if let startTime = readingStartTime, isActivelyReading {
            let inFlightSeconds = Int(Date().timeIntervalSince(startTime).rounded(.down))
            if inFlightSeconds > 0 {
                totalSeconds += inFlightSeconds
            }
        }
        return max(0, totalSeconds / 60)
    }
}

private struct SkimmingPagerSwipeLockConfigurator: UIViewRepresentable {
    let isLocked: Bool

    func makeUIView(context: Context) -> UIView {
        UIView(frame: .zero)
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        DispatchQueue.main.async {
            guard let pagingScrollView = findPagingScrollView(from: uiView) else { return }
            let shouldEnableScroll = !isLocked
            if pagingScrollView.isScrollEnabled != shouldEnableScroll {
                pagingScrollView.isScrollEnabled = shouldEnableScroll
            }
        }
    }

    private func findPagingScrollView(from anchorView: UIView) -> UIScrollView? {
        var current: UIView? = anchorView
        while let view = current {
            if let found = searchPagingScrollView(in: view) {
                return found
            }
            current = view.superview
        }
        return nil
    }

    private func searchPagingScrollView(in root: UIView) -> UIScrollView? {
        if let scrollView = root as? UIScrollView, scrollView.isPagingEnabled {
            return scrollView
        }

        for subview in root.subviews {
            if let found = searchPagingScrollView(in: subview) {
                return found
            }
        }
        return nil
    }
}

private struct SkimmingChapterPage: View {
    let chapter: SkimmingChapterMetadata
    let copy: BooklistCopy
    let rights: GuideRights?
    let summary: SkimmingChapterSummary?
    let isLoading: Bool
    let error: String?
    let onRequestSummary: () -> Void
    let onStartFullReading: () -> Void
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(chapter.title)
                    .font(.title2.bold())
                    .foregroundColor(LanReadColors.ink)
                    .fixedSize(horizontal: false, vertical: true)
                
                if isLoading {
                    loadingSection
                } else if let error {
                    if rights == nil && !AIConsentManager.shared.hasExplicitPermission() {
                        OnlineAIAccessView(onContinue: onRequestSummary)
                    } else {
                        chapterErrorView(error)
                    }
                } else if let summary {
                    summarySections(summary)
                } else {
                    placeholderView
                }
                if let rights {
                    GuideRightsNotice(rights: rights)
                } else if summary != nil {
                    ReadingAdBanner(localOnly: true)
                }
            }
            .padding(24)
            .background(LanReadColors.surface)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .stroke(LanReadColors.rule, lineWidth: 1)
            )
        }
        .scrollIndicators(.hidden)
    }
    
    private var loadingSection: some View {
        VStack(spacing: 12) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: LanReadColors.accent))
            Text(NSLocalizedString("skimming.generating", comment: ""))
                .foregroundColor(LanReadColors.secondary)
            
            // AI 免责声明（底部）
            HStack {
                Image(systemName: "info.circle")
                    .font(.caption2)
                Text(NSLocalizedString("ai.disclaimer", comment: "AI disclaimer"))
                    .font(.caption2)
                Spacer()
            }
            .foregroundColor(LanReadColors.secondary)
        }
        .frame(maxWidth: .infinity)
    }
    
    private func chapterErrorView(_ message: String) -> some View {
        VStack(spacing: 12) {
            Text(message)
                .foregroundColor(LanReadColors.ink)
                .multilineTextAlignment(.center)
            Button(NSLocalizedString("skimming.retry", comment: ""), action: onRequestSummary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(LanReadColors.selection)
                .cornerRadius(12)
        }
        .frame(maxWidth: .infinity)
    }
    
    private func summarySections(_ summary: SkimmingChapterSummary) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            SkimmingTimeBadge(text: copy["minutes"].replacingOccurrences(
                of: "{count}", with: summary.estimatedMinutes.formatted()
            ))
            section(copy["chapterOverview"], icon: "sparkles") {
                if rights != nil {
                    Text(verbatim: summary.aiNarrative)
                        .lineSpacing(6)
                } else {
                    MarkdownText(summary.aiNarrative, lineSpacing: 6, textColor: LanReadColors.ink)
                }
            }
            if !summary.structure.isEmpty {
                section(copy["chapterStructure"], icon: "list.bullet.indent") {
                    ForEach(Array(summary.structure.enumerated()), id: \.offset) { _, point in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(point.label).bold()
                            Text(point.insight).lineSpacing(4)
                        }
                    }
                }
            }
            if !summary.keySentences.isEmpty {
                section(copy["keyPoints"], icon: "quote.bubble") {
                    bullets(summary.keySentences)
                }
            }
            if !summary.keywords.isEmpty {
                section(copy["readerKeywords"], icon: "highlighter") {
                    if let explanations = summary.keywordExplanations, !explanations.isEmpty {
                        ForEach(Array(summary.keywords.enumerated()), id: \.offset) { _, term in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(term).bold()
                                if let explanation = explanations[term] {
                                    Text(explanation).lineSpacing(4)
                                }
                            }
                            .accessibilityElement(children: .combine)
                        }
                    } else {
                        Text(summary.keywords.joined(separator: " · "))
                    }
                }
            }
            if !summary.inspectionQuestions.isEmpty {
                section(copy["questions"], icon: "questionmark.circle") {
                    bullets(summary.inspectionQuestions)
                }
            }
            Button(action: onStartFullReading) {
                HStack {
                    Image(systemName: "arrow.right.circle.fill")
                    Text(NSLocalizedString("skimming.start_chapter_reading", comment: ""))
                }
                .font(.headline)
                .foregroundColor(LanReadColors.paper)
                .padding()
                .frame(maxWidth: .infinity)
                .background(LanReadColors.accent)
                .cornerRadius(16)
            }
            
            // AI 免责声明
            HStack {
                Image(systemName: "info.circle")
                    .font(.caption2)
                    .foregroundColor(LanReadColors.secondary)
                Text(NSLocalizedString("ai.disclaimer", comment: "AI disclaimer"))
                    .font(.caption2)
                    .foregroundColor(LanReadColors.secondary)
                Spacer()
            }
        }
    }
    
    private func section<Content: View>(_ title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .foregroundColor(LanReadColors.ink)
    }

    private func bullets(_ items: [String]) -> some View {
        ForEach(Array(items.enumerated()), id: \.offset) { _, item in
            HStack(alignment: .top, spacing: 8) {
                Text("•").accessibilityHidden(true)
                Text(item).lineSpacing(4)
            }
        }
    }

    private var placeholderView: some View {
        VStack(spacing: 8) {
            Text(NSLocalizedString("skimming.placeholder", comment: ""))
                .foregroundColor(LanReadColors.secondary)
            Button(NSLocalizedString("skimming.generate", comment: ""), action: onRequestSummary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(LanReadColors.selection)
                .cornerRadius(12)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct SkimmingTimeBadge: View {
    let text: String
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "hourglass")
                .foregroundColor(LanReadColors.accent)
            Text(text)
                .font(.subheadline.weight(.medium))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(LanReadColors.selection)
        .cornerRadius(12)
        .foregroundColor(LanReadColors.ink)
    }
}

private struct SkimmingTableOfContentsView: View {
    let chapters: [SkimmingChapterMetadata]
    @Binding var currentChapterIndex: Int
    let summaries: [Int: SkimmingChapterSummary]
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(chapters.indices, id: \.self) { index in
                    Button(action: {
                        currentChapterIndex = index
                        dismiss()
                    }) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(chapters[index].title)
                                    .foregroundColor(LanReadColors.ink)
                                    .fontWeight(index == currentChapterIndex ? .bold : .regular)
                                    .lineLimit(2)
                                if let summary = summaries[index] {
                                    Text(summary.keywords.prefix(3).joined(separator: " • "))
                                        .font(.caption)
                                        .foregroundColor(LanReadColors.secondary)
                                }
                            }
                            Spacer()
                            if summaries[index] != nil {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(LanReadColors.success)
                            }
                        }
                    }
                }
                .listRowBackground(LanReadColors.surface)
            }
            .lanReadList()
            .navigationTitle(NSLocalizedString("reader.toc.title", comment: ""))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(NSLocalizedString("common.cancel", comment: "")) {
                        dismiss()
                    }
                }
            }
        }
    }
}

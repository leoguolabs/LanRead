//
//  ReaderView.swift
//  LanRead
//
//  Created by 郭亮 on 2025/9/10.
//

import SwiftUI
import CoreData
import UIKit
import WebKit

struct ReaderView: View {
    let book: Book
    private let initialLocation: BookmarkLocation?
    
    @FetchRequest private var bookmarks: FetchedResults<Bookmark>
    @StateObject private var appSettings = AppSettings.shared
    @StateObject private var readAloud = ReadAloudPlayer()
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.colorScheme) private var systemColorScheme
    
    @FetchRequest private var highlights: FetchedResults<Highlight>
    init(book: Book, initialLocation: BookmarkLocation? = nil) {
        self.book = book
        self.initialLocation = initialLocation
        _bookmarks = FetchRequest(
            sortDescriptors: [NSSortDescriptor(keyPath: \Bookmark.createdAt, ascending: false)],
            predicate: NSPredicate(format: "book == %@", book)
        )
        _highlights = FetchRequest(
            sortDescriptors: [NSSortDescriptor(keyPath: \Highlight.createdAt, ascending: false)],
            predicate: NSPredicate(format: "book == %@", book)
        )
    }
    
    @State private var chapters: [Chapter] = []
    @State private var tocItems: [TOCItem] = []
    @State private var currentChapterIndex = 0
    @State private var currentTOCFragment: String?
    @State private var tocNavigationToken: Int = 0
    @State private var pendingTOCNavigation: TOCNavigationRequest?
    @State private var highlightNavigationToken: Int = 0
    @State private var pendingHighlightNavigation: HighlightNavigationRequest?
    @State private var isLoading = true
    @State private var loadError: String?
    
    @State private var showingToolbar = false
    @State private var showingTableOfContents = false
    @State private var showingSettings = false
    @State private var selectedTextInfo: SelectedTextInfo?
    @State private var selectionAction: ReaderSelectionAction?
    @State private var showingNoteEditor = false
    @State private var noteDraft = ""
    @State private var showingAIResponse = false
    @State private var customAIQuestionDraft = ""
    @State private var showingSelectionAskComposer = false
    @State private var selectionAskSourceText = ""
    @State private var aiResponseTitle = ""
    @State private var aiResponseContent = ""
    @State private var aiActionInFlight: AIAction?
    @State private var pendingAIText: String?
    @State private var aiInsertionTarget: AIInsertionTarget?
    @State private var isLoadingAIResponse = false
    @State private var aiErrorMessage: String?
    @State private var activeHighlight: TappedHighlight?
    @State private var showingHighlightNoteEditor = false
    @State private var highlightNoteDraft = ""
    @State private var noteDraftHighlightObjectID: NSManagedObjectID?
    @State private var showingHighlightAskComposer = false
    @State private var highlightAIQuestionDraft = ""
    @State private var pendingDeleteHighlight: Highlight?
    @State private var deletingNoteOnly = false
    @State private var showingDeleteConfirmation = false
    @State private var hintMessage: String?
    @State private var showingHighlightsList = false
    @State private var showingBookmarksList = false
    @State private var activeLinkPreview: ReaderLinkPreviewPayload?
    @State private var sharePreviewPayload: HighlightSharePreviewPayload?
    @State private var generatingShareHighlightObjectID: NSManagedObjectID?
    @State private var selectionToolbarMeasuredHeight: CGFloat = 0
    @State private var didApplyInitialLocation = false
    @State private var hasReportedInitialChapterOpenMetric = false
    @State private var pendingSelectionClearWorkItem: DispatchWorkItem?
    @State private var readerReloadToken: Int = 0
    @State private var didEnterBackgroundWhileVisible = false
    
    @State private var scrollOffset: CGFloat = 0
    @State private var lastTapTime: Date = Date()
    
    // 双页模式的拖动反馈
    @State private var spreadDragOffset: CGFloat = 0
    @GestureState private var readingDrag: ReadingDrag?
    @State private var isAnimatingSpreadTurn: Bool = false
    @State private var pendingTapWorkItem: DispatchWorkItem?
    @State private var lastNavigationTapTime: Date?
    @State private var lastWebContentTapTime: Date?
    @State private var touchStartedOnWebAction = false
    @State private var lastSelectionInteractionTime: Date?
    @State private var lastSpreadTurnTime: Date?
    @State private var keyboardHeight: CGFloat = 0
    @FocusState private var isCustomQuestionFieldFocused: Bool
    @FocusState private var isHighlightNoteEditorFocused: Bool
    @FocusState private var isHighlightQuestionFieldFocused: Bool
    private let tapNavigationEdgeRatio: CGFloat = 0.24
    private let chapterPreloadWindow = 2
    @State private var pageTurnAnimationStyle: PageTurnAnimationStyle = .fade
    
    private var effectiveColorScheme: ColorScheme {
        appSettings.theme.colorScheme ?? systemColorScheme
    }

    private enum AIAction {
        case translate
        case explain
        case custom(question: String)
    }

    private enum AIInsertionTarget {
        case selection
        case highlight(Highlight)
    }

    private struct TappedHighlight: Identifiable {
        let id: UUID
        let highlight: Highlight
        let text: String
    }

    private struct HighlightSharePreviewPayload: Identifiable {
        let id = UUID()
        let image: UIImage
        let cardPayload: HighlightShareCardPayload
    }
    
    // Pagination states per chapter
    @StateObject private var singleTurn = SinglePageTurn()
    @StateObject private var spreadTurn = SpreadPageTurn()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pageLayout = ReaderPageLayout.single
    @State private var chapterToOpenAtEnd: Int?
    @State private var readingAnchor: (chapter: Int, page: Int, offset: Int)?
    @State private var relatedIndex: RelatedHighlightIndex?
    @State private var visibleExcerpt: (chapter: Int, page: Int, text: String)?
    @State private var chapterPageIndices: [Int] = []
    @State private var chapterTotalPages: [Int] = []
    @State private var chapterPageCountsMeasured: [Bool] = []
    
    // Reading time tracking
    @State private var readingStartTime: Date?
    @State private var isActivelyReading: Bool = false
    @State private var readingHeartbeatTask: Task<Void, Never>?
    @State private var lastPublishedLiveActivityMinute: Int = -1
    private let readingHeartbeatIntervalNanoseconds: UInt64 = 15_000_000_000
    @Environment(\.scenePhase) private var scenePhase
    
    var body: some View {
        ZStack {
            if isLoading {
                loadingView
            } else if let error = loadError {
                errorView(error)
            } else {
                mainContentView
            }
        }
        .lanReadPage()
        .navigationBarHidden(true)
        .preferredColorScheme(appSettings.theme.colorScheme)
        .statusBar(hidden: pageLayout == .spread || !showingToolbar)
        .task(id: book.objectID) {
            guard let coordinator = viewContext.persistentStoreCoordinator else { return }
            do {
                let index = try await RelatedHighlightIndex.load(
                    excluding: book.objectID, language: appSettings.language.resolved(), coordinator: coordinator
                )
                guard !Task.isCancelled else { return }
                relatedIndex = index.isEmpty ? nil : index
            } catch {
                if !Task.isCancelled { DebugLogger.warning("ReaderView: could not load related highlights") }
            }
        }
        .achievementCelebrationHost(priority: 30)
        .sheet(isPresented: $showingTableOfContents) {
            TableOfContentsView(
                tocItems: tocItems,
                chapters: chapters,
                currentChapterIndex: $currentChapterIndex,
                currentTOCFragment: $currentTOCFragment,
                onSelectTOCItem: handleTOCSelection
            )
        }
        .sheet(isPresented: $showingSettings) {
            ReaderSettingsView()
        }
        .sheet(isPresented: $showingNoteEditor) {
            noteEditorSheet
        }
        .sheet(isPresented: $showingAIResponse, onDismiss: {
            pendingAIText = nil
            aiActionInFlight = nil
            aiInsertionTarget = nil
        }) {
            aiResponseSheet
        }
        .sheet(isPresented: $showingSelectionAskComposer) {
            selectionAskComposerSheet
        }
        .sheet(item: $activeHighlight) { selection in
            highlightActionSheet(for: selection)
        }
        .fullScreenCover(isPresented: $showingHighlightsList) {
            HighlightListSheet(book: book) { location in
                navigateTo(location: location)
            }
        }
        .sheet(isPresented: $showingBookmarksList) {
            BookmarkListSheet(book: book) { location in
                navigateTo(location: location)
            }
        }
        .overlay(alignment: .top) {
            if let hintMessage {
                hintBanner(hintMessage)
                    .padding(.top, 16)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .onAppear {
            reportBookOpenMetric()
            loadBookContent()
            startReadingSession()
            startReadingHeartbeat()
            syncLiveActivityReadingProgressIfNeeded(reason: "onAppear")
        }
        .onDisappear {
            readAloud.stop()
            singleTurn.cancel()
            // Save reading progress when view disappears (e.g., user navigates back)
            stopReadingHeartbeat()
            saveReadingProgress()
            endReadingSession()
            pendingTapWorkItem?.cancel()
            pendingSelectionClearWorkItem?.cancel()
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase != .active { singleTurn.cancel() }
            handleScenePhaseChange(newPhase)
        }
        .onChange(of: readAloud.chapterIndex) { chapter in
            guard let chapter, chapters.indices.contains(chapter), chapter != currentChapterIndex else { return }
            ensurePageArrays()
            chapterToOpenAtEnd = nil
            currentTOCFragment = nil
            pendingTOCNavigation = nil
            pendingHighlightNavigation = nil
            setChapterPageIndex(chapter, 0)
            currentChapterIndex = chapter
        }
        .onChange(of: readAloud.errorMessage) { message in
            if let message { showHint(message) }
        }
        .onChange(of: currentChapterIndex) { chapter in
            if readAloud.chapterIndex != chapter { readAloud.stop() }
            // Save progress when chapter changes
            saveReadingProgress()
            reportChapterOpenMetric()
            selectedTextInfo = nil
            if pendingTOCNavigation?.chapterIndex != currentChapterIndex {
                currentTOCFragment = nil
            }
            preloadNearbyChapterHTML(around: currentChapterIndex)
        }
        .onChange(of: appSettings.readingFontSize) { _ in
            preloadNearbyChapterHTML(around: currentChapterIndex)
        }
        .onChange(of: appSettings.lineSpacing) { _ in
            preloadNearbyChapterHTML(around: currentChapterIndex)
        }
        .onChange(of: appSettings.pageMargins) { _ in
            preloadNearbyChapterHTML(around: currentChapterIndex)
        }
        .onChange(of: selectedTextInfo) { info in
            if info == nil, !showingSelectionAskComposer {
                customAIQuestionDraft = ""
                isCustomQuestionFieldFocused = false
            }
        }
        .onChange(of: effectiveColorScheme) { _ in
            preloadNearbyChapterHTML(around: currentChapterIndex)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { notification in
            handleKeyboardFrameChange(notification)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { notification in
            handleKeyboardFrameChange(notification)
        }
        .sheet(item: $activeLinkPreview) { preview in
            LinkTargetPreviewSheet(
                payload: preview,
                onNavigate: { target in
                    performLinkNavigation(target)
                },
                onStay: {}
            )
        }
    }
    
    // MARK: - View Components
    
    private var loadingView: some View {
        VStack(spacing: 24) {
            ProgressView()
                .scaleEffect(1.2)
                .tint(LanReadColors.accent)
            
            Text(NSLocalizedString("reader.loading_book", comment: ""))
                .font(.system(.body, design: .rounded))
                .foregroundColor(LanReadColors.secondary)
        }
    }
    
    private func errorView(_ error: String) -> some View {
        VStack(spacing: 24) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 50))
                .foregroundColor(LanReadColors.warning)
            
            Text(NSLocalizedString("reader.load_failed", comment: ""))
                .font(.system(.title2, design: .rounded))
                .fontWeight(.semibold)
            
            Text(error)
                .font(.body)
                .foregroundColor(LanReadColors.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Button(action: { dismiss() }) {
                Text(NSLocalizedString("common.back", comment: ""))
                    .font(.system(.body, design: .rounded))
                    .fontWeight(.medium)
                    .foregroundColor(LanReadColors.paper)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 12)
                    .background(LanReadColors.accent)
                    .cornerRadius(12)
            }
        }
    }
    
    private var mainContentView: some View {
        ZStack {
            // Reading content
            GeometryReader { surface in
                GeometryReader { page in
                    if chapters.indices.contains(currentChapterIndex) {
                        let layout = ReaderPageLayout(size: page.size)
                        chapterView(index: currentChapterIndex, geometry: page)
                            .onAppear { pageLayout = layout }
                            .onChange(of: layout) { newLayout in pageLayout = newLayout }
                    }
                }
                // Keep the printed margins inside the interactive surface on iPad.
                .padding(.top, pageLayout == .spread ? 32 : 0)
                .padding(.bottom, pageLayout == .spread ? 20 : 0)
                .contentShape(Rectangle())
                .simultaneousGesture(readingGesture(in: surface))
                .onChange(of: readingDrag) { drag in
                    if drag == nil && (singleTurn.isDragging || spreadDragOffset != 0) {
                        animateBackToOriginalPosition()
                    }
                }
            }
            .ignoresSafeArea(.container, edges: pageLayout == .spread ? .vertical : [])
            
            if pageLayout == .spread {
                LinearGradient(colors: [.clear, .black.opacity(0.10), .clear],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(width: 16)
                    .ignoresSafeArea(.container, edges: .vertical)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }

            if !readAloud.isActive, !showingToolbar, selectedTextInfo == nil, let relatedIndex {
                ReaderRelatedHighlights(index: relatedIndex, pageText: visiblePageText)
                    .padding(.trailing, 16)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            }

            // Elegant toolbar overlay
            VStack(spacing: 0) {
                if showingToolbar {
                    topToolbar
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
                
                Spacer()
                
                if showingToolbar {
                    bottomToolbar
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                if readAloud.isActive && selectedTextInfo == nil {
                    ReadAloudControls(player: readAloud)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.86), value: showingToolbar)
        }
    }

    // Keep the neighboring chapter ready at the edge where the reader will enter it.
    // In the middle of a long chapter only its own WebKit view is needed.
    private func preparedChapterIndices(layout: ReaderPageLayout) -> ClosedRange<Int> {
        let current = currentChapterIndex
        guard isChapterPageCountMeasured(current) else { return current...current }
        let page = layout.firstPage(containing: safeChapterPageIndex(current))
        let nearStart = page <= layout.rawValue
        let nearEnd = page + 2 * layout.rawValue >= safeChapterTotalPages(current)
        let first = nearStart ? max(0, current - 1) : current
        let last = nearEnd ? min(chapters.count - 1, current + 1) : current
        return first...last
    }

    private var currentChapterTitle: String {
        guard chapters.indices.contains(currentChapterIndex) else { return "" }
        let trimmed = chapters[currentChapterIndex].title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed
    }

    private var shouldShowInlineChapterTitle: Bool {
        !showingToolbar && !currentChapterTitle.isEmpty
    }

    private var inlineChapterTitleView: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(currentChapterTitle)
                .accessibilityIdentifier("reader.chapterTitle")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(LanReadColors.secondary)
                .lineLimit(1)
                .padding(.horizontal, CGFloat(max(20.0, appSettings.pageMargins)))

            // Keep one blank line between chapter title and reading content.
            Color.clear
                .frame(height: appSettings.readingFontSize.fontSize)
        }
        .padding(.top, 6)
        .allowsHitTesting(false)
    }

    private var isSelectionInputSessionActive: Bool {
        isCustomQuestionFieldFocused ||
        isHighlightQuestionFieldFocused ||
        showingSelectionAskComposer ||
        showingHighlightAskComposer
    }

    private var visiblePageText: String {
        guard let visibleExcerpt, visibleExcerpt.chapter == currentChapterIndex,
              visibleExcerpt.page == safeChapterPageIndex(currentChapterIndex) else { return "" }
        return visibleExcerpt.text
    }

    private func chapterRenderer(index: Int) -> some View {
        let chapter = chapters[index]
        let activeTOCNavigation = pendingTOCNavigation?.chapterIndex == index ? pendingTOCNavigation : nil
        let activeHighlightNavigation = pendingHighlightNavigation?.chapterIndex == index ? pendingHighlightNavigation : nil

        return ReaderWebView(
            contentID: readerContentID(for: chapter),
            htmlContent: chapter.htmlContent,
            appSettings: appSettings,
            isDarkMode: effectiveColorScheme == .dark,
            reloadToken: readerReloadToken,
            layout: pageLayout,
            isActive: index == currentChapterIndex,
            opensAtEnd: index < currentChapterIndex || chapterToOpenAtEnd == index,
            readingOffset: readingAnchor.flatMap {
                index == currentChapterIndex && $0.chapter == index && $0.page == safeChapterPageIndex(index) ? $0.offset : nil
            },
            onReadingOffset: { page, offset in
                guard index == currentChapterIndex else { return }
                readingAnchor = (index, page, offset)
                if chapterToOpenAtEnd == index { chapterToOpenAtEnd = nil }
            },
            onPageText: relatedIndex == nil || readAloud.isActive ? nil : { page, text in
                guard index == currentChapterIndex else { return }
                visibleExcerpt = (index, page, text)
            },
            currentPageIndex: Binding(
                get: {
                    if index == currentChapterIndex { return safeChapterPageIndex(index) }
                    return index < currentChapterIndex ? pageLayout.firstPage(containing: safeChapterTotalPages(index) - 1) : 0
                },
                set: { newValue in
                    guard index == currentChapterIndex else { return }
                    let previousPage = safeChapterPageIndex(index)
                    setChapterPageIndex(index, newValue)
                    if readAloud.isActive && previousPage != safeChapterPageIndex(index) {
                        saveReadingProgress()
                    }
                }
            ),
            totalPages: Binding(
                get: { safeChapterTotalPages(index) },
                set: { newValue in
                    setChapterTotalPages(index, newValue)
                    if chapterToOpenAtEnd == index { chapterToOpenAtEnd = nil }
                }
            ),
            selectionAction: index == currentChapterIndex ? $selectionAction : .constant(nil),
            highlights: highlightsForChapter(index),
            tocNavigationFragment: activeTOCNavigation?.fragment,
            tocNavigationToken: activeTOCNavigation?.token ?? 0,
            highlightTextOffset: activeHighlightNavigation?.textOffset,
            highlightSearchText: activeHighlightNavigation?.searchText,
            highlightNavigationToken: activeHighlightNavigation?.token ?? 0,
            pageTurnStyle: pageTurnAnimationStyle,
            spreadTurn: pageLayout == .spread && index == currentChapterIndex ? spreadTurn : nil,
            singleTurn: pageLayout == .single ? singleTurn : nil,
            isSelectionInputFocused: isSelectionInputSessionActive,
            onToolbarToggle: {
                handleTap()
            },
            onContentTouchStart: { targetsAction in
                touchStartedOnWebAction = targetsAction
            },
            onTextSelection: { info in
                guard !isSelectionInputSessionActive else { return }
                let cleaned = sanitizedSelectionText(info.text)
                if cleaned.isEmpty {
                    // WebKit also sends collapsed caret ranges for ordinary taps on text.
                    guard selectedTextInfo != nil else { return }
                    lastSelectionInteractionTime = Date()
                    pendingSelectionClearWorkItem?.cancel()
                    let clearTask = DispatchWorkItem {
                        self.selectedTextInfo = nil
                    }
                    pendingSelectionClearWorkItem = clearTask
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.22, execute: clearTask)
                } else {
                    lastSelectionInteractionTime = Date()
                    pendingSelectionClearWorkItem?.cancel()
                    pendingSelectionClearWorkItem = nil
                    pendingTapWorkItem?.cancel()
                    let updatedInfo = SelectedTextInfo(
                        text: cleaned,
                        startOffset: info.startOffset,
                        endOffset: info.endOffset,
                        rect: info.rect,
                        pageIndex: info.pageIndex,
                        canContinueToNextPage: info.canContinueToNextPage,
                        isSplitParagraphTailRegion: info.isSplitParagraphTailRegion
                    )
                    if readAloud.isActive && readAloud.state != .paused {
                        readAloud.togglePlayback()
                    }
                    selectedTextInfo = updatedInfo
                    let feedback = UISelectionFeedbackGenerator()
                    feedback.selectionChanged()
                }
            },
            onHighlightTap: { info in
                handleHighlightTap(info)
            },
            onContentLinkTap: { info in
                handleContentLinkTap(info, sourceChapterIndex: index)
            },
            readAloudRequest: readAloud.request?.chapter == index ? readAloud.request : nil,
            spokenRange: readAloud.chapterIndex == index ? readAloud.passage?.range : nil,
            onReadAloudText: { request, blocks in
                readAloud.receive(blocks, for: request)
            }
        )
    }

    private func chapterView(index: Int, geometry: GeometryProxy) -> some View {
        ZStack(alignment: .top) {
            // Content WebView with horizontal pagination
            // 为页码显示预留空间：页码高度约50px（包括padding和背景）
            let pageIndicatorHeight: CGFloat = 36
            let webViewHeight = geometry.size.height - pageIndicatorHeight
            ZStack {
                ForEach(preparedChapterIndices(layout: pageLayout), id: \.self) { chapterIndex in
                    let active = chapterIndex == index
                    chapterRenderer(index: chapterIndex)
                        .opacity(active || pageLayout == .single ? 1 : 0)
                        .allowsHitTesting(active)
                        .accessibilityHidden(!active)
                }
            }
            .frame(width: geometry.size.width, height: webViewHeight)
            .overlay {
                if pageLayout == .spread {
                    SpreadPageTurnOverlay(turn: spreadTurn)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .onDisappear { spreadTurn.cancel() }
                }
            }
            .clipped()
            .onChange(of: geometry.size) { _ in singleTurn.cancel() }
            .onChange(of: appSettings.pageMargins) { _ in
                // 版心变化后，保持页码在合法范围
                clampCurrentPage(index)
            }
            .onChange(of: appSettings.readingFontSize) { _ in
                clampCurrentPage(index)
            }
            .onChange(of: appSettings.lineSpacing) { _ in
                clampCurrentPage(index)
            }
            
            // 滑动视觉反馈
            if pageLayout == .spread && !reduceMotion {
                let progress = min(1, abs(spreadDragOffset) / max(1, geometry.size.width * 0.14))
                HStack(spacing: 0) {
                    LanReadColors.paper.opacity(progress * (spreadDragOffset > 0 ? 0.32 : 0.08))
                    LanReadColors.paper.opacity(progress * (spreadDragOffset < 0 ? 0.32 : 0.08))
                }
                .frame(height: webViewHeight)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            
            if !readAloud.isActive && (safeChapterTotalPages(index) > 1 || pageLayout == .spread) {
                let firstPage = pageLayout.firstPage(containing: safeChapterPageIndex(index))
                let total = safeChapterTotalPages(index)
                VStack(spacing: 0) {
                    Spacer().frame(height: webViewHeight)
                    HStack(spacing: 0) {
                        ForEach(0..<pageLayout.rawValue, id: \.self) { column in
                            let page = firstPage + column + 1
                            ZStack {
                                if page <= total {
                                    Text("\(page) / \(total)")
                                        .accessibilityIdentifier("reader.page.\(column)")
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(LanReadColors.secondary)
                    .frame(height: pageIndicatorHeight)
                }
                .allowsHitTesting(false)
            }

            if let info = selectedTextInfo {
                selectionToolbar(for: info, in: geometry)
            }

            if shouldShowInlineChapterTitle {
                VStack(spacing: 0) {
                    inlineChapterTitleView
                    Spacer()
                }
                .frame(width: pageLayout == .spread ? geometry.size.width / 2 : geometry.size.width,
                       height: webViewHeight, alignment: .top)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(width: geometry.size.width, height: geometry.size.height)
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }

    private func sanitizedSelectionText(_ rawText: String) -> String {
        SelectionTextSanitizer.sanitizedForHighlightAndAI(rawText)
    }
    
    private func normalizeTOCFragment(_ fragment: String?) -> String? {
        guard let fragment else { return nil }
        let cleaned = fragment.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return nil }
        return cleaned.hasPrefix("#") ? String(cleaned.dropFirst()) : cleaned
    }

    private func preloadNearbyChapterHTML(around index: Int) {
        guard !chapters.isEmpty else { return }
        guard chapters.indices.contains(index) else { return }

        let minIndex = max(0, index - 1)
        let maxIndex = min(chapters.count - 1, index + chapterPreloadWindow)
        let candidateIndices = Array(minIndex...maxIndex)

        for chapterIndex in candidateIndices {
            let chapter = chapters[chapterIndex]
            ReaderWebView.preloadChapterHTML(
                contentID: readerContentID(for: chapter),
                htmlContent: chapter.htmlContent,
                fontSize: appSettings.readingFontSize.fontSize,
                lineSpacing: appSettings.lineSpacing,
                isDarkMode: effectiveColorScheme == .dark,
                pageMargins: Int(appSettings.pageMargins)
            )
        }
    }

    private func handleTOCSelection(chapterIndex: Int, fragment: String?) {
        readAloud.stop()
        let normalizedFragment = normalizeTOCFragment(fragment)
        currentChapterIndex = chapterIndex
        currentTOCFragment = normalizedFragment

        tocNavigationToken += 1
        pendingTOCNavigation = TOCNavigationRequest(
            chapterIndex: chapterIndex,
            fragment: normalizedFragment,
            token: tocNavigationToken
        )
    }

    private func readerContentID(for chapter: Chapter) -> String {
        let id = ReaderWebView.makeContentID(bookID: book.id, chapterOrder: chapter.order)
        guard book.fileFormat == PublishedReadingGuide.fileFormat else { return id }
        return id + "|" + appSettings.language.resolved().rawValue
    }

    private func handleContentLinkTap(_ info: ReaderLinkTapInfo, sourceChapterIndex: Int) {
        let href = info.href.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !href.isEmpty else { return }
        suppressNavigationForWebContentTap()

        if let target = resolveLinkNavigationTarget(href: href, sourceChapterIndex: sourceChapterIndex, isExternalHint: info.isExternal) {
            selectedTextInfo = nil
            pendingSelectionClearWorkItem?.cancel()
            pendingSelectionClearWorkItem = nil
            if book.fileFormat == PublishedReadingGuide.fileFormat,
               target.externalURL?.scheme == "mailto", target.externalURL?.path == GuideRights.email {
                performLinkNavigation(target)
                return
            }
            if let previewPayload = makeLinkPreviewPayload(for: target) {
                activeLinkPreview = previewPayload
            } else {
                showHint(NSLocalizedString("reader.link.unsupported", comment: ""))
            }
            return
        }

        showHint(NSLocalizedString("reader.link.unsupported", comment: ""))
    }

    private func makeLinkPreviewPayload(for target: ReaderLinkNavigationTarget) -> ReaderLinkPreviewPayload? {
        if target.externalURL != nil {
            return ReaderLinkPreviewPayload(
                target: target,
                chapterTitle: nil,
                chapterHTMLContent: nil
            )
        }

        guard let chapterIndex = target.destinationChapterIndex,
              chapters.indices.contains(chapterIndex) else {
            return nil
        }

        let chapter = chapters[chapterIndex]
        return ReaderLinkPreviewPayload(
            target: target,
            chapterTitle: chapter.title,
            chapterHTMLContent: chapter.htmlContent
        )
    }

    private func performLinkNavigation(_ target: ReaderLinkNavigationTarget) {
        if let externalURL = target.externalURL {
            UIApplication.shared.open(externalURL)
            return
        }

        guard let chapterIndex = target.destinationChapterIndex else { return }
        let normalizedFragment = normalizeTOCFragment(target.fragment)
        let isSameChapter = chapterIndex == currentChapterIndex

        if isSameChapter && normalizedFragment == nil { return }

        readAloud.stop()
        if !isSameChapter {
            ensurePageArrays()
            setChapterPageIndex(chapterIndex, 0)
        }

        currentChapterIndex = chapterIndex
        currentTOCFragment = normalizedFragment

        if let normalizedFragment {
            tocNavigationToken += 1
            pendingTOCNavigation = TOCNavigationRequest(
                chapterIndex: chapterIndex,
                fragment: normalizedFragment,
                token: tocNavigationToken
            )
        } else {
            pendingTOCNavigation = nil
        }
    }

    private func resolveLinkNavigationTarget(
        href: String,
        sourceChapterIndex: Int,
        isExternalHint: Bool
    ) -> ReaderLinkNavigationTarget? {
        if isExternalHref(href) || isExternalHint {
            let candidateURL = URL(string: href)
            guard let candidateURL else { return nil }
            return ReaderLinkNavigationTarget(
                href: href,
                sourceChapterIndex: sourceChapterIndex,
                destinationChapterIndex: nil,
                fragment: nil,
                externalURL: candidateURL
            )
        }

        let parts = splitHref(href)
        if parts.path == nil && parts.fragment == nil {
            return nil
        }

        let destinationChapterIndex: Int
        if let rawPath = parts.path {
            let resolvedCandidates = candidateResolvedPaths(for: rawPath, sourceChapterIndex: sourceChapterIndex)
            if let matchedChapter = resolvedCandidates.compactMap({ matchedChapterIndex(forResolvedPath: $0) }).first {
                destinationChapterIndex = matchedChapter
            } else if parts.fragment != nil {
                destinationChapterIndex = sourceChapterIndex
            } else {
                return nil
            }
        } else {
            destinationChapterIndex = sourceChapterIndex
        }

        return ReaderLinkNavigationTarget(
            href: href,
            sourceChapterIndex: sourceChapterIndex,
            destinationChapterIndex: destinationChapterIndex,
            fragment: parts.fragment,
            externalURL: nil
        )
    }

    private func isExternalHref(_ href: String) -> Bool {
        guard let scheme = URLComponents(string: href)?.scheme?.lowercased() else {
            return false
        }
        return ["http", "https", "mailto", "tel", "sms"].contains(scheme)
    }

    private func splitHref(_ href: String) -> (path: String?, fragment: String?) {
        var pathPart = href
        var fragmentPart: String?

        if let hashIndex = href.firstIndex(of: "#") {
            pathPart = String(href[..<hashIndex])
            let rawFragment = String(href[href.index(after: hashIndex)...])
            fragmentPart = rawFragment
        }

        if let queryIndex = pathPart.firstIndex(of: "?") {
            pathPart = String(pathPart[..<queryIndex])
        }

        let normalizedPath = pathPart.trimmingCharacters(in: .whitespacesAndNewlines)
        let path = normalizedPath.isEmpty ? nil : normalizedPath
        return (path: path, fragment: normalizeTOCFragment(fragmentPart))
    }

    private func candidateResolvedPaths(for rawPath: String, sourceChapterIndex: Int) -> [String] {
        var candidates: [String] = []
        let relativeCandidate = resolveArchivePath(rawPath, sourceChapterIndex: sourceChapterIndex)
        if !relativeCandidate.isEmpty {
            candidates.append(relativeCandidate)
        }

        let absoluteCandidate = normalizeArchivePath(rawPath)
        if !absoluteCandidate.isEmpty && !candidates.contains(absoluteCandidate) {
            candidates.append(absoluteCandidate)
        }
        return candidates
    }

    private func normalizedTOCHrefPath(_ href: String) -> String? {
        let parts = splitHref(href)
        guard let path = parts.path else { return nil }
        let normalized = normalizeArchivePath(path)
        return normalized.isEmpty ? nil : normalized
    }

    private func resolveArchivePath(_ rawPath: String, sourceChapterIndex: Int) -> String {
        let trimmed = rawPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }

        if trimmed.hasPrefix("/") {
            return normalizeArchivePath(trimmed)
        }

        guard let sourcePath = sourceChapterPath(for: sourceChapterIndex), !sourcePath.isEmpty else {
            return normalizeArchivePath(trimmed)
        }

        let sourceDirectory = (sourcePath as NSString).deletingLastPathComponent
        if sourceDirectory.isEmpty {
            return normalizeArchivePath(trimmed)
        }
        return normalizeArchivePath(sourceDirectory + "/" + trimmed)
    }

    private func sourceChapterPath(for chapterIndex: Int) -> String? {
        if chapters.indices.contains(chapterIndex) {
            let chapterPath = normalizeArchivePath(chapters[chapterIndex].sourceHref ?? "")
            if !chapterPath.isEmpty {
                return chapterPath
            }
        }

        for item in tocItems where item.chapterIndex == chapterIndex {
            if let path = normalizedTOCHrefPath(item.href), !path.isEmpty {
                return path
            }
        }
        return nil
    }

    private func matchedChapterIndex(forResolvedPath resolvedPath: String) -> Int? {
        guard !resolvedPath.isEmpty else { return nil }
        let normalizedTarget = normalizeArchivePath(resolvedPath).lowercased()
        let targetFileName = (normalizedTarget as NSString).lastPathComponent

        for (index, chapter) in chapters.enumerated() {
            let sourcePath = normalizeArchivePath(chapter.sourceHref ?? "").lowercased()
            guard !sourcePath.isEmpty else { continue }
            if sourcePath == normalizedTarget {
                return index
            }
        }

        if !targetFileName.isEmpty {
            for (index, chapter) in chapters.enumerated() {
                let sourcePath = normalizeArchivePath(chapter.sourceHref ?? "").lowercased()
                guard !sourcePath.isEmpty else { continue }
                let fileName = (sourcePath as NSString).lastPathComponent
                if fileName == targetFileName {
                    return index
                }
            }
        }

        for item in tocItems {
            guard let tocPath = normalizedTOCHrefPath(item.href)?.lowercased(), !tocPath.isEmpty else { continue }
            if tocPath == normalizedTarget {
                return item.chapterIndex
            }
            if !targetFileName.isEmpty {
                let tocFileName = (tocPath as NSString).lastPathComponent
                if tocFileName == targetFileName {
                    return item.chapterIndex
                }
            }
        }

        return nil
    }

    private func normalizeArchivePath(_ rawPath: String) -> String {
        var path = (rawPath.removingPercentEncoding ?? rawPath)
            .replacingOccurrences(of: "\\", with: "/")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        while path.hasPrefix("/") {
            path.removeFirst()
        }

        var segments: [String] = []
        for rawSegment in path.split(separator: "/", omittingEmptySubsequences: true) {
            let segment = String(rawSegment)
            if segment == "." {
                continue
            }
            if segment == ".." {
                if !segments.isEmpty {
                    segments.removeLast()
                }
                continue
            }
            segments.append(segment)
        }

        return segments.joined(separator: "/")
    }
    
    private var topToolbar: some View {
        HStack(spacing: 16) {
            // Back button
            Button(action: { 
                // Save reading progress before dismissing
                saveReadingProgress()
                dismiss() 
            }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(LanReadColors.ink)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(LanReadColors.ink.opacity(0.08))
                            .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
                    )
            }
            .accessibilityIdentifier("reader.back")
            
            VStack(alignment: .leading, spacing: 2) {
                Text(book.displayTitle)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .lineLimit(1)
                
                if !chapters.isEmpty {
                    Text(chapters[currentChapterIndex].title)
                        .accessibilityIdentifier("reader.chapterTitle")
                        .font(.system(size: 13, weight: .regular, design: .rounded))
                        .foregroundColor(LanReadColors.secondary)
                        .lineLimit(1)
                }
            }
            
            Spacer()
            
            // Table of contents
            Button(action: { showingTableOfContents = true }) {
                Image(systemName: "list.bullet")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(LanReadColors.ink)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(LanReadColors.ink.opacity(0.08))
                            .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
                    )
            }
            .accessibilityLabel(Text("reader.toc.title"))

            // Settings
            Button(action: { showingSettings = true }) {
                Image(systemName: "textformat.size")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(LanReadColors.ink)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(LanReadColors.ink.opacity(0.08))
                            .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
                    )
            }
            .accessibilityLabel(Text("reading.settings.title"))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(
            LanReadColors.surface,
            in: RoundedRectangle(cornerRadius: 0)
        )
    }
    
    private func startReadAloud(selection: SelectedTextInfo? = nil) {
        var range: NSRange?
        if let selection {
            guard selection.startOffset >= 0, selection.endOffset > selection.startOffset else {
                showHint(NSLocalizedString("reader.selection.required", comment: ""))
                return
            }
            range = NSRange(location: selection.startOffset, length: selection.endOffset - selection.startOffset)
            lastSelectionInteractionTime = Date()
        }
        pendingTapWorkItem?.cancel()
        pendingSelectionClearWorkItem?.cancel()
        selectedTextInfo = nil
        showingToolbar = false
        pageTurnAnimationStyle = .fade
        readAloud.start(chapters: chapters, chapter: currentChapterIndex, title: book.displayTitle,
                        language: book.language, selection: range)
    }

    private var bottomToolbar: some View {
        VStack(spacing: 16) {
            // Chapter progress indicator
            if chapters.count > 1 {
                HStack(spacing: 8) {
                    Text("\(currentChapterIndex + 1)")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(LanReadColors.secondary)
                        .frame(minWidth: 30)
                    
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            // Track
                            Capsule()
                                .fill(LanReadColors.ink.opacity(0.1))
                                .frame(height: 4)
                            
                            // Progress
                            Capsule()
                                .fill(LanReadColors.accent)
                                .frame(width: geometry.size.width * CGFloat(currentChapterIndex + 1) / CGFloat(chapters.count), height: 4)
                        }
                    }
                    .frame(height: 4)
                    
                    Text("\(chapters.count)")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(LanReadColors.secondary)
                        .frame(minWidth: 30)
                }
                .padding(.horizontal, 20)
            }
            
            // Action buttons
            HStack(spacing: 0) {
                if !readAloud.isActive {
                    toolbarButton(icon: "headphones", action: { startReadAloud() })
                        .accessibilityLabel(Text("reader.speech.start"))
                        .accessibilityIdentifier("reader.speech.start")
                }
                toolbarButton(icon: currentBookmark == nil ? "bookmark" : "bookmark.fill", action: { toggleBookmark() }, isActive: currentBookmark != nil)
                    .accessibilityLabel(currentBookmark == nil ? Text("bookmark.add") : Text("bookmark.remove"))
                toolbarButton(icon: "highlighter", action: { openHighlightsAndNotes() })
                    .accessibilityLabel(Text("highlight.list.title"))
                bookmarkListToolbarButton
                    .accessibilityLabel(Text("bookmark.list.title"))
            }
            .padding(.horizontal, 8)
        }
        .padding(.vertical, 16)
        .background(
            LanReadColors.surface,
            in: RoundedRectangle(cornerRadius: 0)
        )
    }
    
    private func toolbarButton(icon: String, action: @escaping () -> Void, isActive: Bool = false) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(isActive ? LanReadColors.accent : LanReadColors.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(isActive ? LanReadColors.accent.opacity(0.12) : Color.clear)
                )
        }
    }

    private var bookmarkListToolbarButton: some View {
        Button(action: { openBookmarksList() }) {
            ZStack {
                Image(systemName: "bookmark")
                    .font(.system(size: 17, weight: .light))
                    .foregroundColor(LanReadColors.ink.opacity(0.25))
                    .offset(x: -4, y: 3)
                Image(systemName: "bookmark")
                    .font(.system(size: 17, weight: .light))
                    .foregroundColor(LanReadColors.ink.opacity(0.5))
                    .offset(x: -2, y: 1.5)
                Image(systemName: "bookmark.fill")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundColor(LanReadColors.ink)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.clear)
            )
        }
    }

    // MARK: - Selection & Notes

    private func selectionToolbar(for info: SelectedTextInfo, in geometry: GeometryProxy) -> some View {
        let toolbarWidth = min(max(geometry.size.width - 16, 320), 820)
        let canContinueSelection = shouldShowContinueSelectionButton(for: info)
        let panelOnTop = shouldPlaceSelectionPanelAtTop(for: info, in: geometry, canContinueSelection: canContinueSelection)
        let panelAlignment: Alignment = panelOnTop ? .top : .bottom
        let toolbarTopPadding = geometry.safeAreaInsets.top + (showingToolbar ? 88 : 12)
        let toolbarBottomPadding = geometry.safeAreaInsets.bottom + (showingToolbar ? 124 : 12)

        return VStack(spacing: 12) {
            if canContinueSelection {
                Button(action: continueSelectionToNextPage) {
                    Label(NSLocalizedString("reader.selection.continue_next_page", comment: ""), systemImage: "arrow.right.circle.fill")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(LanReadColors.paper)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(
                            Capsule(style: .continuous)
                                .fill(LanReadColors.accent)
                        )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 10)
                .padding(.top, 6)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    selectionActionButton(
                        title: NSLocalizedString("reader.highlight.action", comment: ""),
                        systemImage: "highlighter",
                        tint: LanReadColors.accent,
                        action: { commitHighlight(note: nil) }
                    )

                    selectionActionButton(
                        title: NSLocalizedString("reader.speech.selection", comment: ""),
                        systemImage: "speaker.wave.2.fill",
                        tint: LanReadColors.accent,
                        action: { startReadAloud(selection: info) }
                    )
                    .accessibilityIdentifier("reader.speech.selection")

                    selectionActionButton(
                        title: NSLocalizedString("reader.note.add", comment: ""),
                        systemImage: "note.text",
                        tint: LanReadColors.accent,
                        action: { prepareNoteEditor() }
                    )

                    selectionActionButton(
                        title: NSLocalizedString("reader.ai.explain", comment: ""),
                        systemImage: "brain.head.profile",
                        tint: LanReadColors.accent,
                        action: { startAIRequest(.explain) }
                    )

                    selectionActionButton(
                        title: NSLocalizedString("reader.ai.translate", comment: ""),
                        systemImage: "globe",
                        tint: LanReadColors.accent,
                        action: { startAIRequest(.translate) }
                    )

                    selectionActionButton(
                        title: NSLocalizedString("common.copy", comment: ""),
                        systemImage: "doc.on.doc",
                        tint: LanReadColors.secondary,
                        action: { handleCopySelectedText() }
                    )
                }
                .padding(.horizontal, 10)
                .padding(.top, 6)
                .padding(.bottom, 4)
            }

            Button(action: openSelectionAskComposer) {
                HStack(spacing: 10) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(LanReadColors.accent.opacity(0.9))
                        .frame(width: 24, height: 24)

                    Text(NSLocalizedString("reader.ai.question.placeholder", comment: ""))
                        .font(.system(size: 16))
                        .foregroundColor(LanReadColors.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(LanReadColors.accent.opacity(0.9))
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(LanReadColors.selection)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(LanReadColors.ink.opacity(0.1), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 10)
            .padding(.bottom, 8)
        }
        .frame(width: toolbarWidth)
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
        .background(LanReadColors.surface, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(LanReadColors.ink.opacity(0.09))
        )
        .background(
            GeometryReader { proxy in
                Color.clear.preference(
                    key: SelectionToolbarHeightPreferenceKey.self,
                    value: proxy.size.height
                )
            }
        )
        .onPreferenceChange(SelectionToolbarHeightPreferenceKey.self) { measuredHeight in
            guard measuredHeight.isFinite, measuredHeight > 0 else { return }
            guard abs(selectionToolbarMeasuredHeight - measuredHeight) > 0.5 else { return }
            selectionToolbarMeasuredHeight = measuredHeight
        }
        .shadow(color: Color.black.opacity(0.12), radius: 18, x: 0, y: 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: panelAlignment)
        .padding(.top, panelOnTop ? toolbarTopPadding : 0)
        .padding(.bottom, panelOnTop ? 0 : toolbarBottomPadding)
        .transition(.move(edge: panelOnTop ? .top : .bottom).combined(with: .opacity))
        .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.84, blendDuration: 0.08), value: selectedTextInfo)
        .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.84, blendDuration: 0.08), value: panelOnTop)
    }

    private var selectionAskComposerSheet: some View {
        let trimmedQuestion = customAIQuestionDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let canSubmitQuestion = !trimmedQuestion.isEmpty && !isLoadingAIResponse
        let quoteText = selectionAskSourceText.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedText = quoteText.isEmpty ? NSLocalizedString("common.no_content", comment: "") : quoteText

        return NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(NSLocalizedString("reader.selection.title", comment: ""), systemImage: "quote.opening")
                            .font(.footnote)
                            .foregroundColor(LanReadColors.secondary)

                        Text(resolvedText)
                            .font(.system(size: 16, design: .serif))
                            .foregroundColor(LanReadColors.ink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(12)
                    .background(LanReadColors.surface)
                    .cornerRadius(12)
                }
                .padding(.horizontal, 16)
                .padding(.top, 18)
                .padding(.bottom, 24)
            }
            .lanReadPage()
            .navigationTitle(NSLocalizedString("reader.ai.ask", comment: ""))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(NSLocalizedString("common.close", comment: "")) {
                        dismissSelectionAskComposer(clearDraft: true)
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                HStack(alignment: .bottom, spacing: 10) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(LanReadColors.accent.opacity(0.9))
                        .frame(width: 24, height: 24)

                    TextField(
                        NSLocalizedString("reader.ai.question.placeholder", comment: ""),
                        text: $customAIQuestionDraft,
                        axis: .vertical
                    )
                    .textInputAutocapitalization(.sentences)
                    .lineLimit(1...4)
                    .fixedSize(horizontal: false, vertical: true)
                    .submitLabel(.send)
                    .accessibilityIdentifier("reader.selection.question.input")
                    .focused($isCustomQuestionFieldFocused)
                    .onSubmit {
                        submitSelectionCustomAIQuestion()
                    }

                    Button {
                        submitSelectionCustomAIQuestion()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(canSubmitQuestion ? LanReadColors.accent : LanReadColors.secondary.opacity(0.22))
                                .frame(width: 30, height: 30)
                            Image(systemName: "arrow.up")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(LanReadColors.paper)
                        }
                    }
                    .disabled(!canSubmitQuestion)
                    .accessibilityLabel(NSLocalizedString("reader.ai.question.send", comment: ""))
                    .accessibilityIdentifier("reader.selection.question.send")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(LanReadColors.surface)
                .overlay(alignment: .top) {
                    Divider()
                        .opacity(0.55)
                }
            }
        }
        .onAppear {
            scheduleSelectionQuestionFieldFocus()
        }
        .onDisappear {
            isCustomQuestionFieldFocused = false
        }
    }

    private func shouldShowContinueSelectionButton(for info: SelectedTextInfo) -> Bool {
        guard info.canContinueToNextPage else { return false }
        guard chapters.indices.contains(currentChapterIndex) else { return false }
        return info.pageIndex == safeChapterPageIndex(currentChapterIndex)
    }

    private func continueSelectionToNextPage() {
        guard let info = selectedTextInfo, shouldShowContinueSelectionButton(for: info) else { return }
        suppressNavigationForWebContentTap()
        let action = ReaderSelectionAction(type: .continueToNextPage)
        selectionAction = action
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            if self.selectionAction?.id == action.id {
                self.selectionAction = nil
            }
        }
    }

    private func selectionActionButton(title: String, systemImage: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(tint)
                Text(title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(LanReadColors.ink)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 12)
            .background(
                Capsule(style: .continuous)
                    .fill(LanReadColors.selection)
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(LanReadColors.ink.opacity(0.08), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func selectionPreviewCard(
        text: String,
        maxHeight: CGFloat,
        lineLimit: Int,
        minHeight: CGFloat = 0,
        title: String = NSLocalizedString("reader.selection.title", comment: "")
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.footnote)
                .foregroundColor(LanReadColors.secondary)

            Text(text)
                .font(.system(size: 16, design: .serif))
                .foregroundColor(LanReadColors.ink)
                .multilineTextAlignment(.leading)
                .lineLimit(lineLimit)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(minHeight: minHeight, maxHeight: maxHeight, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(LanReadColors.selection)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(LanReadColors.ink.opacity(0.1), lineWidth: 1)
                )
        )
    }
    private func selectionToolbarEstimatedHeight(canContinueSelection: Bool) -> CGFloat {
        let fallbackHeight: CGFloat = canContinueSelection ? 230 : 188
        return max(selectionToolbarMeasuredHeight, fallbackHeight)
    }

    private func shouldPlaceSelectionPanelAtTop(
        for info: SelectedTextInfo,
        in geometry: GeometryProxy,
        canContinueSelection: Bool
    ) -> Bool {
        let hasFiniteRect =
            info.rect.minX.isFinite &&
            info.rect.minY.isFinite &&
            info.rect.width.isFinite &&
            info.rect.height.isFinite &&
            info.rect != .zero
        guard hasFiniteRect else { return false }

        let topReserved = geometry.safeAreaInsets.top + (showingToolbar ? 88 : 12)
        let bottomReserved = geometry.safeAreaInsets.bottom + (showingToolbar ? 124 : 12)
        let safeTop = topReserved
        let safeBottom = max(safeTop + 1, geometry.size.height - bottomReserved)
        let panelHeight = selectionToolbarEstimatedHeight(canContinueSelection: canContinueSelection)
        let panelClearance: CGFloat = 14
        let topPanelMaxY = min(safeBottom, safeTop + panelHeight + panelClearance)
        let bottomPanelMinY = max(safeTop, safeBottom - panelHeight - panelClearance)

        let selectionMinY = min(max(info.rect.minY, safeTop), safeBottom)
        let selectionMaxY = min(max(info.rect.maxY, safeTop), safeBottom)
        guard selectionMaxY > selectionMinY else { return false }

        let topOverlap = max(0, min(selectionMaxY, topPanelMaxY) - selectionMinY)
        let bottomOverlap = max(0, selectionMaxY - max(selectionMinY, bottomPanelMinY))
        let overlapBias: CGFloat = 2

        if bottomOverlap > topOverlap + overlapBias {
            return true
        }
        if topOverlap > bottomOverlap + overlapBias {
            return false
        }

        let gapToTopPanel = max(0, selectionMinY - topPanelMaxY)
        let gapToBottomPanel = max(0, bottomPanelMinY - selectionMaxY)
        if gapToBottomPanel < gapToTopPanel {
            return true
        }
        if gapToTopPanel < gapToBottomPanel {
            return false
        }

        let selectionMidY = (selectionMinY + selectionMaxY) * 0.5
        let threshold = safeTop + (safeBottom - safeTop) * 0.56
        return selectionMidY >= threshold
    }

    private func handleHighlightTap(_ info: HighlightTapInfo) {
        suppressNavigationForWebContentTap()
        guard let target = highlights.first(where: { $0.id == info.id }) else {
            DebugLogger.error("ReaderView: 未找到点击的高亮，id=\(info.id)")
            return
        }
        let tappedText = info.text.trimmingCharacters(in: .whitespacesAndNewlines)
        let storedText = target.selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        activeHighlight = TappedHighlight(id: info.id, highlight: target, text: tappedText.isEmpty ? storedText : tappedText)
        selectedTextInfo = nil
    }

    private func prepareNoteEditor() {
        guard selectedTextInfo != nil else {
            showHint(NSLocalizedString("reader.selection.required", comment: ""))
            return
        }
        noteDraft = ""
        showingNoteEditor = true
    }

    private func openHighlightsAndNotes() {
        showingHighlightsList = true
    }

    private func openBookmarksList() {
        showingBookmarksList = true
    }

    private func navigateTo(location: BookmarkLocation) {
        readAloud.stop()
        guard !chapters.isEmpty else {
            DebugLogger.warning("[HighlightNav] navigateTo: chapters 为空，跳过")
            return
        }

        let targetChapter = min(max(location.chapterIndex, 0), chapters.count - 1)
        let targetFragment = normalizeTOCFragment(location.tocFragment)
        ensurePageArrays()
        currentChapterIndex = targetChapter
        setChapterPageIndex(targetChapter, max(0, location.pageIndex))
        DebugLogger.info("[HighlightNav] navigateTo: 设置 chapter=\(targetChapter), 初始page=\(location.pageIndex)")

        currentTOCFragment = targetFragment
        if let targetFragment {
            tocNavigationToken += 1
            pendingTOCNavigation = TOCNavigationRequest(
                chapterIndex: targetChapter,
                fragment: targetFragment,
                token: tocNavigationToken
            )
            DebugLogger.info("ReaderView: navigateTo 设置 TOC fragment=\(targetFragment), token=\(tocNavigationToken)")
        } else {
            pendingTOCNavigation = nil
        }

        if let textOffset = location.textOffset {
            highlightNavigationToken += 1
            pendingHighlightNavigation = HighlightNavigationRequest(
                chapterIndex: targetChapter,
                textOffset: textOffset,
                token: highlightNavigationToken
            )
            DebugLogger.info("[HighlightNav] navigateTo: 已设置 pendingHighlightNavigation, token=\(highlightNavigationToken), textOffset=\(textOffset)")
        } else {
            DebugLogger.warning("[HighlightNav] navigateTo: textOffset 为 nil，仅使用 pageIndex=\(location.pageIndex) 回退定位")
        }
    }

    private func handleCopySelectedText() {
        guard let info = selectedTextInfo else {
            showHint(NSLocalizedString("reader.copy.selection_required", comment: ""))
            return
        }
        UIPasteboard.general.string = info.text
        let feedback = UINotificationFeedbackGenerator()
        feedback.notificationOccurred(.success)
        showHint(NSLocalizedString("reader.copy.success", comment: ""))
    }

    private func handleCopyHighlightText(_ resolvedText: String) {
        guard !resolvedText.isEmpty else {
            showHint(NSLocalizedString("reader.copy.selection_required", comment: ""))
            return
        }
        UIPasteboard.general.string = resolvedText
        let feedback = UINotificationFeedbackGenerator()
        feedback.notificationOccurred(.success)
        showHint(NSLocalizedString("reader.copy.success", comment: ""))
    }

    private func syncHighlightNoteDraftIfNeeded(for highlight: Highlight, force: Bool = false) {
        guard force || noteDraftHighlightObjectID != highlight.objectID else { return }
        noteDraftHighlightObjectID = highlight.objectID
        highlightNoteDraft = highlight.note ?? ""
    }

    private func saveHighlightNoteDraftIfNeeded(for highlight: Highlight) {
        guard noteDraftHighlightObjectID == highlight.objectID,
              !highlight.isDeleted, highlight.managedObjectContext != nil else { return }
        let trimmedDraft = highlightNoteDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedStored = highlight.note?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard trimmedDraft != trimmedStored else { return }

        highlight.note = trimmedDraft.isEmpty ? nil : trimmedDraft
        highlight.updatedAt = Date()
        do {
            try viewContext.save()
        } catch {
            DebugLogger.error("ReaderView: 保存高亮笔记失败", error: error)
            showHint(NSLocalizedString("reader.highlight.save_failed", comment: ""))
        }
    }

    private func openHighlightNoteEditor(for highlight: Highlight) {
        syncHighlightNoteDraftIfNeeded(for: highlight, force: true)
        showingHighlightNoteEditor = true
    }

    private func submitHighlightCustomAIQuestion(for highlight: Highlight) {
        let question = highlightAIQuestionDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else {
            showHint(NSLocalizedString("reader.ai.question.empty", comment: ""))
            return
        }
        highlightAIQuestionDraft = ""
        showingHighlightAskComposer = false
        isHighlightQuestionFieldFocused = false
        isHighlightNoteEditorFocused = false
        saveHighlightNoteDraftIfNeeded(for: highlight)
        activeHighlight = nil
        startAIRequest(.custom(question: question), sourceText: highlight.selectedText, targetHighlight: highlight)
    }

    private func openSelectionAskComposer() {
        guard let info = selectedTextInfo else {
            showHint(NSLocalizedString("reader.selection.required", comment: ""))
            return
        }
        let trimmed = sanitizedSelectionText(info.text)
        guard !trimmed.isEmpty else {
            showHint(NSLocalizedString("reader.selection.required", comment: ""))
            return
        }
        pendingSelectionClearWorkItem?.cancel()
        selectionAskSourceText = trimmed
        customAIQuestionDraft = ""
        showingSelectionAskComposer = true
        scheduleSelectionQuestionFieldFocus()
    }

    private func dismissSelectionAskComposer(clearDraft: Bool = false) {
        isCustomQuestionFieldFocused = false
        showingSelectionAskComposer = false
        if clearDraft {
            customAIQuestionDraft = ""
        }
    }

    private func scheduleSelectionQuestionFieldFocus() {
        guard showingSelectionAskComposer else { return }
        DispatchQueue.main.async {
            guard showingSelectionAskComposer else { return }
            isCustomQuestionFieldFocused = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            guard showingSelectionAskComposer else { return }
            isCustomQuestionFieldFocused = true
        }
    }

    private func submitSelectionCustomAIQuestion() {
        let question = customAIQuestionDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else {
            showHint(NSLocalizedString("reader.ai.question.empty", comment: ""))
            return
        }
        let sourceText = sanitizedSelectionText(selectionAskSourceText)
        guard !sourceText.isEmpty else {
            showHint(NSLocalizedString("reader.ai.selection_required", comment: ""))
            return
        }
        customAIQuestionDraft = ""
        dismissSelectionAskComposer()
        startAIRequest(.custom(question: question), sourceText: sourceText)
    }

    private func startAIRequest(_ action: AIAction, sourceText: String? = nil, targetHighlight: Highlight? = nil) {
        var resolvedText = sanitizedSelectionText(sourceText ?? "")
        if resolvedText.isEmpty, let info = selectedTextInfo?.text {
            let sanitizedInfo = sanitizedSelectionText(info)
            if !sanitizedInfo.isEmpty {
                resolvedText = sanitizedInfo
            }
        }
        if resolvedText.isEmpty, let highlight = targetHighlight?.selectedText {
            let sanitizedHighlight = sanitizedSelectionText(highlight)
            if !sanitizedHighlight.isEmpty {
                resolvedText = sanitizedHighlight
            }
        }

        guard !resolvedText.isEmpty else {
            showHint(NSLocalizedString("reader.ai.selection_required", comment: ""))
            return
        }
        guard !isLoadingAIResponse else { return }

        let customQuestion: String?
        switch action {
        case .custom(let question):
            let trimmedQuestion = question.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedQuestion.isEmpty else {
                showHint(NSLocalizedString("reader.ai.question.empty", comment: ""))
                return
            }
            customQuestion = trimmedQuestion
        default:
            customQuestion = nil
        }

        aiActionInFlight = action
        aiInsertionTarget = targetHighlight != nil ? .highlight(targetHighlight!) : (selectedTextInfo != nil ? .selection : nil)
        switch action {
        case .translate:
            aiResponseTitle = NSLocalizedString("reader.ai.translate", comment: "")
        case .explain:
            aiResponseTitle = NSLocalizedString("reader.ai.explain", comment: "")
        case .custom:
            aiResponseTitle = NSLocalizedString("reader.ai.ask", comment: "")
        }
        aiResponseContent = ""
        aiErrorMessage = nil
        showingAIResponse = true
        guard AIConsentManager.shared.hasExplicitPermission() else {
            pendingAIText = resolvedText
            return
        }
        pendingAIText = nil
        isLoadingAIResponse = true

        let text = resolvedText
        Task {
            do {
                let result: String
                switch action {
                case .translate:
                    result = try await ReadingAIService.shared.translate(text: text, targetLanguage: appSettings.translationLanguage)
                case .explain:
                    result = try await ReadingAIService.shared.explain(text: text, locale: appSettings.language)
                case .custom:
                    result = try await ReadingAIService.shared.ask(
                        question: customQuestion ?? "",
                        about: text,
                        locale: appSettings.language
                    )
                }

                await MainActor.run {
                    aiResponseContent = result.trimmingCharacters(in: .whitespacesAndNewlines)
                    isLoadingAIResponse = false
                }
            } catch {
                DebugLogger.error("ReaderView: AI 请求失败", error: error)
                await MainActor.run {
                    aiErrorMessage = error.localizedDescription
                    isLoadingAIResponse = false
                }
            }
        }
    }

    private func submitCustomAIQuestion() {
        submitSelectionCustomAIQuestion()
    }

    private var canInsertAIContent: Bool {
        guard aiErrorMessage == nil else { return false }
        guard !isLoadingAIResponse else { return false }
        return aiInsertionTarget != nil && !aiResponseContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func insertAIContentIntoNote() {
        let content = aiResponseContent.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty else { return }
        guard let target = aiInsertionTarget else { return }

        switch target {
        case .highlight(let highlight):
            let existing = highlight.note?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if existing.isEmpty {
                highlight.note = content
            } else {
                highlight.note = existing + "\n\n" + content
            }
            highlight.updatedAt = Date()

            do {
                try viewContext.save()
                showHint(NSLocalizedString("highlight.action.insert_success", comment: ""))
            } catch {
                DebugLogger.error("ReaderView: 保存AI笔记失败", error: error)
                showHint(NSLocalizedString("reader.highlight.save_failed", comment: ""))
            }
        case .selection:
            commitHighlight(note: content)
        }

        aiInsertionTarget = nil
        showingAIResponse = false
        aiActionInFlight = nil
    }

    private func showHint(_ message: String) {
        withAnimation(.easeInOut(duration: 0.2)) {
            hintMessage = message
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            withAnimation(.easeInOut(duration: 0.2)) {
                hintMessage = nil
            }
        }
    }

    private func commitHighlight(note: String?) {
        guard let info = selectedTextInfo else {
            showHint(NSLocalizedString("reader.selection.required", comment: ""))
            return
        }

        let trimmed = sanitizedSelectionText(info.text)
        guard !trimmed.isEmpty else { return }

        let start = min(info.startOffset, info.endOffset)
        let end = max(info.startOffset, info.endOffset)
        guard start < end else { return }

        guard let startPosition = encodeAnchor(
            chapterIndex: currentChapterIndex,
            pageIndex: info.pageIndex,
            offset: start
        ), let endPosition = encodeAnchor(
            chapterIndex: currentChapterIndex,
            pageIndex: info.pageIndex,
            offset: end
        ) else {
            showHint(NSLocalizedString("reader.highlight.failed", comment: ""))
            return
        }

        let highlight = Highlight(context: viewContext)
        highlight.id = UUID()
        highlight.selectedText = trimmed
        highlight.startPosition = startPosition
        highlight.endPosition = endPosition
        if currentChapterIndex < chapters.count {
            highlight.chapter = chapters[currentChapterIndex].title
        }
        highlight.pageNumber = Int32(max(0, info.pageIndex))
        let colorHex = Color.yellow.hexString
        highlight.colorHex = colorHex
        let trimmedNote = note?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !trimmedNote.isEmpty {
            highlight.note = trimmedNote
        }
        highlight.createdAt = Date()
        highlight.updatedAt = Date()
        highlight.book = book

        do {
            try viewContext.save()
            let action = ReaderSelectionAction(type: .highlight(colorHex: colorHex))
            selectionAction = action
            DispatchQueue.main.async {
                if self.selectionAction?.id == action.id {
                    self.selectionAction = nil
                }
            }
            let feedback = UINotificationFeedbackGenerator()
            feedback.notificationOccurred(.success)
            showHint(trimmedNote.isEmpty ? NSLocalizedString("reader.highlight.saved", comment: "") : NSLocalizedString("reader.highlight.saved_with_note", comment: ""))
            selectedTextInfo = nil
        } catch {
            DebugLogger.error("ReaderView: 保存高亮失败", error: error)
            showHint(NSLocalizedString("reader.highlight.save_failed", comment: ""))
        }
    }

    private func highlightsForChapter(_ chapterIndex: Int) -> [ReaderHighlight] {
        highlights.compactMap { highlight in
            guard let start = decodeAnchor(from: highlight.startPosition),
                  let end = decodeAnchor(from: highlight.endPosition),
                  start.chapterIndex == chapterIndex,
                  end.chapterIndex == chapterIndex else {
                return nil
            }

            return ReaderHighlight(
                id: highlight.id,
                startOffset: start.offset,
                endOffset: end.offset,
                colorHex: highlight.colorHex
            )
        }
    }

    private func encodeAnchor(chapterIndex: Int, pageIndex: Int, offset: Int) -> String? {
        let anchor = SelectionAnchor(chapterIndex: chapterIndex, pageIndex: pageIndex, offset: offset)
        guard let data = try? JSONEncoder().encode(anchor) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private func decodeAnchor(from string: String?) -> SelectionAnchor? {
        guard let string,
              let data = string.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(SelectionAnchor.self, from: data)
    }

    private var noteEditorSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                if let text = selectedTextInfo?.text {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(NSLocalizedString("reader.selection.title", comment: ""))
                            .font(.footnote)
                            .foregroundColor(LanReadColors.secondary)
                        Text(text)
                            .font(.system(size: 15, design: .serif))
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(LanReadColors.surface)
                            .cornerRadius(10)
                    }
                }

                TextEditor(text: $noteDraft)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 180)
                    .padding(8)
                    .background(LanReadColors.surface)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(LanReadColors.ink.opacity(0.08))
                    )

                Spacer()
            }
            .padding()
            .lanReadPage()
            .navigationTitle(NSLocalizedString("reader.note.add", comment: ""))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(NSLocalizedString("common.cancel", comment: "")) {
                        showingNoteEditor = false
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(NSLocalizedString("common.save", comment: "")) {
                        commitHighlight(note: noteDraft)
                        showingNoteEditor = false
                    }
                    .disabled(noteDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func highlightActionSheet(for selection: TappedHighlight) -> some View {
        let highlight = selection.highlight
        return NavigationStack {
            ZStack {
                highlightActionSheetContent(for: selection)
                    .blur(radius: showingHighlightAskComposer ? 10 : 0)
                    .allowsHitTesting(!showingHighlightAskComposer)
                    .animation(.easeInOut(duration: 0.2), value: showingHighlightAskComposer)

                if showingHighlightAskComposer {
                    Color.black.opacity(0.001)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                        .onTapGesture {
                            dismissHighlightAskComposer()
                        }

                    GeometryReader { geometry in
                        highlightAskComposer(for: selection, in: geometry)
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .lanReadPage()
            .navigationTitle(NSLocalizedString("highlight.action.title", comment: ""))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                if !showingHighlightNoteEditor {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(NSLocalizedString("common.close", comment: "")) {
                            dismissHighlightAskComposer(clearDraft: true)
                            isHighlightNoteEditorFocused = false
                            saveHighlightNoteDraftIfNeeded(for: highlight)
                            activeHighlight = nil
                        }
                    }
                }
            }
            .navigationDestination(isPresented: $showingHighlightNoteEditor) {
                highlightNoteEditorSheet(for: highlight)
            }
        }
        .alert(
            deletingNoteOnly ? NSLocalizedString("highlight.action.delete_note_confirm", comment: "") : NSLocalizedString("highlight.action.delete_highlight_confirm", comment: ""),
            isPresented: $showingDeleteConfirmation
        ) {
            Button(
                deletingNoteOnly ? NSLocalizedString("highlight.action.delete_note", comment: "") : NSLocalizedString("highlight.action.delete_highlight", comment: ""),
                role: .destructive
            ) {
                handleHighlightDeletion()
            }
            Button(NSLocalizedString("common.cancel", comment: ""), role: .cancel) {
                pendingDeleteHighlight = nil
                deletingNoteOnly = false
            }
        }
        .sheet(item: $sharePreviewPayload) { payload in
            HighlightSharePreviewSheet(initialImage: payload.image, cardPayload: payload.cardPayload)
        }
        .onAppear {
            syncHighlightNoteDraftIfNeeded(for: highlight)
        }
        .onDisappear {
            dismissHighlightAskComposer(clearDraft: true)
            isHighlightNoteEditorFocused = false
            saveHighlightNoteDraftIfNeeded(for: highlight)
            noteDraftHighlightObjectID = nil
        }
        .onChange(of: showingHighlightAskComposer) { isShowing in
            if isShowing {
                scheduleHighlightQuestionFieldFocus()
            }
        }
    }

    private func highlightActionSheetContent(for selection: TappedHighlight) -> some View {
        let highlight = selection.highlight
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(NSLocalizedString("highlight.action.content", comment: ""))
                        .font(.footnote)
                        .foregroundColor(LanReadColors.secondary)
                    Text(selection.text)
                        .font(.system(size: 16, design: .serif))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(LanReadColors.surface)
                        .cornerRadius(12)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(NSLocalizedString("highlight.action.note", comment: ""))
                        .font(.footnote)
                        .foregroundColor(LanReadColors.secondary)
                    Button {
                        openHighlightNoteEditor(for: highlight)
                    } label: {
                        HStack(alignment: .center, spacing: 10) {
                            let note = highlight.note?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                            Text(note.isEmpty ? NSLocalizedString("highlight.action.note_edit_placeholder", comment: "") : note)
                                .font(.body)
                                .foregroundColor(note.isEmpty ? LanReadColors.secondary : LanReadColors.ink)
                                .multilineTextAlignment(.leading)
                                .lineLimit(1)
                                .truncationMode(.tail)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            Image(systemName: "square.and.pencil")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(LanReadColors.secondary)
                                .padding(.top, 2)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(LanReadColors.surface)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(LanReadColors.ink.opacity(0.08))
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 24)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                let columns = [
                    GridItem(.flexible(minimum: 120), spacing: 10),
                    GridItem(.flexible(minimum: 120), spacing: 10)
                ]
                LazyVGrid(columns: columns, spacing: 10) {
                    Button {
                        saveHighlightNoteDraftIfNeeded(for: highlight)
                        activeHighlight = nil
                        startAIRequest(.explain, sourceText: highlight.selectedText, targetHighlight: highlight)
                    } label: {
                        Label(NSLocalizedString("reader.ai.explain", comment: ""), systemImage: "brain.head.profile")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        saveHighlightNoteDraftIfNeeded(for: highlight)
                        activeHighlight = nil
                        startAIRequest(.translate, sourceText: highlight.selectedText, targetHighlight: highlight)
                    } label: {
                        Label(NSLocalizedString("reader.ai.translate", comment: ""), systemImage: "globe")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        handleCopyHighlightText(selection.text)
                    } label: {
                        Label(NSLocalizedString("highlight.action.copy_highlight", comment: ""), systemImage: "doc.on.doc")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        openHighlightAskComposer()
                    } label: {
                        Label(NSLocalizedString("reader.ai.ask", comment: ""), systemImage: "sparkles")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        isHighlightNoteEditorFocused = false
                        saveHighlightNoteDraftIfNeeded(for: highlight)
                        generateSharePreview(for: highlight)
                    } label: {
                        if isGeneratingShare(for: highlight) {
                            ProgressView()
                                .frame(maxWidth: .infinity, minHeight: 40)
                        } else {
                            Label(NSLocalizedString("highlight.list.share_note", comment: ""), systemImage: "square.and.arrow.up")
                                .font(.system(size: 15, weight: .semibold))
                                .frame(maxWidth: .infinity, minHeight: 40)
                        }
                    }
                    .disabled(generatingShareHighlightObjectID != nil)
                    .buttonStyle(.bordered)

                    Button(role: .destructive) {
                        isHighlightNoteEditorFocused = false
                        saveHighlightNoteDraftIfNeeded(for: highlight)
                        requestHighlightDeletion(highlight, noteOnly: false)
                    } label: {
                        Label(NSLocalizedString("highlight.action.delete_highlight", comment: ""), systemImage: "trash.slash")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .buttonStyle(.bordered)
                    .tint(.red)
                }

                adBannerSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .background(LanReadColors.surface)
            .overlay(alignment: .top) {
                Divider()
                    .opacity(0.55)
            }
        }
    }

    private func highlightAskComposer(for selection: TappedHighlight, in geometry: GeometryProxy) -> some View {
        let highlight = selection.highlight
        let composerWidth = min(max(geometry.size.width - 16, 320), 820)
        let trimmedQuestion = highlightAIQuestionDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let canSubmitQuestion = !trimmedQuestion.isEmpty && !isLoadingAIResponse
        let screenHeight = UIScreen.main.bounds.height
        let containerConsumedHeight = max(0, screenHeight - geometry.size.height)
        let keyboardAdditionalInset = max(0, keyboardHeight - containerConsumedHeight)
        let defaultBottomPadding = geometry.safeAreaInsets.bottom + 12
        let keyboardPinnedBottomPadding = max(defaultBottomPadding, keyboardAdditionalInset + 6)
        let resolvedText = selection.text
        let panelChromeHeight: CGFloat = 124
        let availablePreviewSpace = max(
            96,
            geometry.size.height - geometry.safeAreaInsets.top - keyboardPinnedBottomPadding - panelChromeHeight
        )
        let previewMaxHeight = min(320, availablePreviewSpace)
        let previewMinHeight = min(140, previewMaxHeight)
        let previewLineLimit = max(4, Int((previewMaxHeight / 22).rounded(.down)))

        return VStack(spacing: 10) {
            selectionPreviewCard(
                text: resolvedText.isEmpty ? NSLocalizedString("common.no_content", comment: "") : resolvedText,
                maxHeight: previewMaxHeight,
                lineLimit: previewLineLimit,
                minHeight: previewMinHeight,
                title: NSLocalizedString("highlight.action.content", comment: "")
            )

            HStack(alignment: .bottom, spacing: 10) {
                Image(systemName: "sparkles")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(LanReadColors.accent.opacity(0.9))
                    .frame(width: 24, height: 24)

                TextField(
                    NSLocalizedString("reader.ai.question.placeholder", comment: ""),
                    text: $highlightAIQuestionDraft,
                    axis: .vertical
                )
                .textInputAutocapitalization(.sentences)
                .lineLimit(1...4)
                .fixedSize(horizontal: false, vertical: true)
                .submitLabel(.send)
                .focused($isHighlightQuestionFieldFocused)
                .onSubmit {
                    submitHighlightCustomAIQuestion(for: highlight)
                }

                Button {
                    submitHighlightCustomAIQuestion(for: highlight)
                } label: {
                    ZStack {
                        Circle()
                            .fill(canSubmitQuestion ? LanReadColors.accent : LanReadColors.secondary.opacity(0.22))
                            .frame(width: 30, height: 30)
                        Image(systemName: "arrow.up")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(LanReadColors.paper)
                    }
                }
                .disabled(!canSubmitQuestion)
                .accessibilityLabel(NSLocalizedString("reader.ai.question.send", comment: ""))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(LanReadColors.selection)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(LanReadColors.ink.opacity(0.1), lineWidth: 1)
                    )
            )
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
        .background(LanReadColors.surface, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(LanReadColors.ink.opacity(0.09))
        )
        .shadow(color: Color.black.opacity(0.12), radius: 18, x: 0, y: 8)
        .frame(width: composerWidth)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .padding(.horizontal, 8)
        .padding(.bottom, keyboardPinnedBottomPadding)
        .onAppear {
            scheduleHighlightQuestionFieldFocus()
        }
    }

    private func openHighlightAskComposer() {
        highlightAIQuestionDraft = ""
        isHighlightNoteEditorFocused = false
        isCustomQuestionFieldFocused = false
        showingHighlightAskComposer = true
        scheduleHighlightQuestionFieldFocus()
    }

    private func dismissHighlightAskComposer(clearDraft: Bool = false) {
        isHighlightQuestionFieldFocused = false
        showingHighlightAskComposer = false
        if clearDraft {
            highlightAIQuestionDraft = ""
        }
    }

    private func scheduleHighlightQuestionFieldFocus() {
        guard showingHighlightAskComposer else { return }
        DispatchQueue.main.async {
            guard showingHighlightAskComposer else { return }
            isHighlightQuestionFieldFocused = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            guard showingHighlightAskComposer else { return }
            isHighlightQuestionFieldFocused = true
        }
    }

    private func highlightNoteEditorSheet(for highlight: Highlight) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(highlight.selectedText)
                .font(.system(size: 15, design: .serif))
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(LanReadColors.surface)
                .cornerRadius(10)

            TextEditor(text: $highlightNoteDraft)
                .scrollContentBackground(.hidden)
                .font(.body)
                .focused($isHighlightNoteEditorFocused)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(8)
                .background(LanReadColors.surface)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(LanReadColors.ink.opacity(0.08))
                )
        }
        .padding()
        .lanReadPage()
        .navigationTitle(NSLocalizedString("highlight.list.edit_note", comment: ""))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        #endif
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(NSLocalizedString("common.cancel", comment: "")) {
                    isHighlightNoteEditorFocused = false
                    syncHighlightNoteDraftIfNeeded(for: highlight, force: true)
                    showingHighlightNoteEditor = false
                }
            }

            ToolbarItem(placement: .confirmationAction) {
                Button(NSLocalizedString("common.save", comment: "")) {
                    isHighlightNoteEditorFocused = false
                    saveHighlightNoteDraftIfNeeded(for: highlight)
                    showingHighlightNoteEditor = false
                }
            }
        }
        .onAppear {
            syncHighlightNoteDraftIfNeeded(for: highlight, force: true)
            DispatchQueue.main.async {
                isHighlightNoteEditorFocused = true
            }
        }
        .onDisappear {
            isHighlightNoteEditorFocused = false
        }
    }

    private var aiResponseSheet: some View {
        NavigationStack {
            VStack(spacing: 16) {
                if isLoadingAIResponse {
                    VStack(spacing: 12) {
                        ProgressView()
                            .progressViewStyle(.circular)
                        Text(NSLocalizedString("ai.generating", comment: ""))
                            .font(.footnote)
                            .foregroundColor(LanReadColors.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                } else if let pendingAIText, let action = aiActionInFlight {
                    ScrollView {
                        OnlineAIAccessView {
                            if case .highlight(let highlight) = aiInsertionTarget {
                                startAIRequest(action, sourceText: pendingAIText, targetHighlight: highlight)
                            } else {
                                startAIRequest(action, sourceText: pendingAIText)
                            }
                        }
                    }
                } else if let error = aiErrorMessage {
                    Text(error)
                        .accessibilityIdentifier("reader.ai.response.error")
                        .font(.body)
                        .foregroundColor(LanReadColors.secondary)
                        .multilineTextAlignment(.center)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .center)
                } else {
                    ScrollView {
                        Text(aiResponseContent.isEmpty ? NSLocalizedString("common.no_content", comment: "") : aiResponseContent)
                            .accessibilityIdentifier("reader.ai.response.text")
                            .font(.system(size: 16, design: .serif))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 4)
                    }
                }

                if canInsertAIContent {
                    Button(action: { insertAIContentIntoNote() }) {
                        Label(NSLocalizedString("highlight.action.insert_ai", comment: ""), systemImage: "note.text.badge.plus")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(LanReadColors.paper)
                    .tint(LanReadColors.accent)
                }

                adBannerFooter
            }
            .padding()
            .lanReadPage()
            .navigationTitle(aiResponseTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(NSLocalizedString("common.close", comment: "")) {
                        showingAIResponse = false
                        aiInsertionTarget = nil
                        aiActionInFlight = nil
                    }
                }
            }
        }
    }

    private func requestHighlightDeletion(_ highlight: Highlight, noteOnly: Bool) {
        pendingDeleteHighlight = highlight
        deletingNoteOnly = noteOnly
        showingDeleteConfirmation = true
    }

    private func noteText(for highlight: Highlight) -> String? {
        guard let note = highlight.note?.trimmingCharacters(in: .whitespacesAndNewlines), !note.isEmpty else {
            return nil
        }
        return note
    }

    private func generateSharePreview(for highlight: Highlight) {
        let payload = HighlightShareCardPayload.make(for: highlight, appSettings: appSettings)
        let highlightObjectID = highlight.objectID
        generatingShareHighlightObjectID = highlightObjectID
        DebugLogger.info("ReaderView: 开始生成分享图 - \(book.displayTitle)")

        Task {
            do {
                let image = try await HighlightShareCardRenderer.renderImage(payload: payload, frameStyle: .none)
                await MainActor.run {
                    generatingShareHighlightObjectID = nil
                    sharePreviewPayload = HighlightSharePreviewPayload(image: image, cardPayload: payload)
                    DebugLogger.info("ReaderView: 分享图生成成功 - \(book.displayTitle)")
                }
            } catch {
                await MainActor.run {
                    generatingShareHighlightObjectID = nil
                    showHint(NSLocalizedString("highlight.share.generate_failed.message", comment: ""))
                }
                DebugLogger.error("ReaderView: 分享图生成失败", error: error)
            }
        }
    }

    private func isGeneratingShare(for highlight: Highlight) -> Bool {
        generatingShareHighlightObjectID == highlight.objectID
    }

    private func handleHighlightDeletion() {
        guard let highlight = pendingDeleteHighlight else { return }

        if deletingNoteOnly {
            highlight.note = nil
            highlight.updatedAt = Date()
        } else {
            viewContext.delete(highlight)
        }

        do {
            try viewContext.save()
            if deletingNoteOnly {
                showHint(NSLocalizedString("highlight.action.delete_note_success", comment: ""))
            } else {
                showHint(NSLocalizedString("highlight.action.delete_highlight_success", comment: ""))
                activeHighlight = nil
            }
        } catch {
            DebugLogger.error("ReaderView: 删除高亮/笔记失败", error: error)
            showHint(NSLocalizedString("reader.highlight.save_failed", comment: ""))
        }

        pendingDeleteHighlight = nil
        deletingNoteOnly = false
    }

    @ViewBuilder
    private var adBannerSection: some View {
        if !FreeGuidePolicy.isPermanentlyFree(book) {
            ReadingAdBanner()
        }
    }

    @ViewBuilder
    private var adBannerFooter: some View {
        if appSettings.offersAds && !FreeGuidePolicy.isPermanentlyFree(book) {
            Spacer(minLength: 0)
            adBannerSection
        }
    }

    private func hintBanner(_ message: String) -> some View {
        Text(message)
            .font(.system(size: 14, weight: .semibold, design: .rounded))
            .foregroundColor(LanReadColors.ink)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(LanReadColors.surface)
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(0.15), radius: 10, x: 0, y: 6)
            .padding(.horizontal, 20)
    }

    private func handleKeyboardFrameChange(_ notification: Notification) {
        let userInfo = notification.userInfo ?? [:]
        let duration = (userInfo[UIResponder.keyboardAnimationDurationUserInfoKey] as? NSNumber)?.doubleValue ?? 0.25
        let curveValue = (userInfo[UIResponder.keyboardAnimationCurveUserInfoKey] as? NSNumber)?.intValue ?? UIView.AnimationCurve.easeInOut.rawValue
        let keyboardFrame = (userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue ?? CGRect(
            x: 0,
            y: UIScreen.main.bounds.maxY,
            width: 0,
            height: 0
        )

        let screenBounds = UIScreen.main.bounds
        let overlap = max(0, screenBounds.maxY - keyboardFrame.minY)
        let animation = keyboardAnimation(duration: duration, curveValue: curveValue)

        withAnimation(animation) {
            keyboardHeight = overlap
        }
    }

    private func keyboardAnimation(duration: Double, curveValue: Int) -> Animation {
        let clampedDuration = max(0.12, duration)
        let curve = UIView.AnimationCurve(rawValue: curveValue) ?? .easeInOut

        switch curve {
        case .easeIn:
            return .easeIn(duration: clampedDuration)
        case .easeOut:
            return .easeOut(duration: clampedDuration)
        case .linear:
            return .linear(duration: clampedDuration)
        case .easeInOut:
            return .easeInOut(duration: clampedDuration)
        @unknown default:
            return .easeInOut(duration: clampedDuration)
        }
    }
    
    // MARK: - Helper Methods
    
    private var currentBookmark: Bookmark? {
        bookmarks.first { bookmark in
            Int(bookmark.chapterIndex) == currentChapterIndex &&
            pageLayout.firstPage(containing: Int(bookmark.pageIndex)) ==
                pageLayout.firstPage(containing: safeChapterPageIndex(currentChapterIndex))
        }
    }
    
    private func toggleBookmark() {
        guard !chapters.isEmpty, currentChapterIndex < chapters.count else { return }
        if let existing = currentBookmark {
            deleteBookmark(existing)
        } else {
            addBookmark()
        }
    }
    
    private func addBookmark() {
        ensurePageArrays()
        let bookmark = Bookmark(context: viewContext)
        bookmark.id = UUID()
        bookmark.createdAt = Date()
        bookmark.chapterIndex = Int32(currentChapterIndex)
        bookmark.pageIndex = Int32(safeChapterPageIndex(currentChapterIndex))
        bookmark.chapterTitle = chapters[currentChapterIndex].title
        bookmark.colorHex = Bookmark.defaultColorHex
        bookmark.book = book
        
        do {
            try viewContext.save()
            DebugLogger.success("ReaderView: 已添加书签 - 章节 \(currentChapterIndex + 1)，页码 \(safeChapterPageIndex(currentChapterIndex) + 1)")
        } catch {
            DebugLogger.error("ReaderView: 添加书签失败", error: error)
        }
    }
    
    private func deleteBookmark(_ bookmark: Bookmark) {
        let chapter = bookmark.chapterIndex + 1
        let page = bookmark.pageIndex + 1
        viewContext.delete(bookmark)
        do {
            try viewContext.save()
            DebugLogger.info("ReaderView: 已删除书签 - 章节 \(chapter)，页码 \(page)")
        } catch {
            DebugLogger.error("ReaderView: 删除书签失败", error: error)
        }
    }
    
    private func handleTap() {
        let now = Date()
        if now.timeIntervalSince(lastTapTime) < 0.3 {
            // Double tap - do nothing or custom action
            return
        }
        lastTapTime = now
        
        withAnimation(.spring(response: 0.35, dampingFraction: 0.86)) {
            showingToolbar.toggle()
        }
    }
    
    private func loadBookContent() {
        isLoading = true
        loadError = nil
        let storedPath = book.filePath
        let isPublishedGuide = book.fileFormat == PublishedReadingGuide.fileFormat
        let author = book.author
        let rightsCopy = BooklistCopy(language: appSettings.language)
        
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                guard let resolution = BookFileLocator.resolveFileURL(from: storedPath) else {
                    DebugLogger.error("ReaderView: 无法找到书籍文件，存储路径: \(storedPath)")
                    DispatchQueue.main.async {
                        self.loadError = NSLocalizedString("reader.error.file_missing", comment: "")
                        self.isLoading = false
                    }
                    return
                }
                
                let fileURL = resolution.url
                let normalizedPath = resolution.preferredStoredPath
                
                let metadata = try isPublishedGuide
                    ? PublishedReadingGuide.read(from: fileURL).readerMetadata(author: author, rightsCopy: rightsCopy)
                    : EPubParser.parseEPub(from: fileURL)
                
                DispatchQueue.main.async {
                    self.chapters = metadata.chapters
                    self.tocItems = metadata.tocItems

                    // Historical data may contain chapter count in totalPages.
                    // Repair it with parser-estimated total pages when needed.
                    let minimumReasonableTotalPages = max(metadata.chapters.count, 1)
                    let parsedTotalPages = max(metadata.totalPages, minimumReasonableTotalPages)
                    if Int(self.book.totalPages) <= minimumReasonableTotalPages {
                        self.book.totalPages = Int32(min(parsedTotalPages, Int(Int32.max)))
                    }
                    
                    if self.book.filePath != normalizedPath {
                        self.book.filePath = normalizedPath
                        do {
                            try self.viewContext.save()
                            DebugLogger.info("ReaderView: 已规范化书籍路径为 \(normalizedPath)")
                        } catch {
                            DebugLogger.error("ReaderView: 保存规范化书籍路径失败", error: error)
                        }
                    }
                    
                    if !applyInitialLocationIfAvailable() {
                        restoreReadingProgress()
                    }

                    if !self.hasReportedInitialChapterOpenMetric {
                        self.reportChapterOpenMetric()
                    }
                    
                    self.isLoading = false
                    self.preloadNearbyChapterHTML(around: self.currentChapterIndex)
                }
            } catch {
                DispatchQueue.main.async {
                    self.loadError = error.localizedDescription
                    self.isLoading = false
                }
            }
        }
    }
    
    private func applyInitialLocationIfAvailable() -> Bool {
        guard let location = initialLocation, !didApplyInitialLocation else { return false }
        guard !chapters.isEmpty else { return false }
        didApplyInitialLocation = true
        
        let targetChapter = min(max(location.chapterIndex, 0), chapters.count - 1)
        let targetFragment = normalizeTOCFragment(location.tocFragment)
        ensurePageArrays()
        currentChapterIndex = targetChapter
        setChapterPageIndex(targetChapter, max(0, location.pageIndex))
        DebugLogger.info("ReaderView: 应用书签定位到章节 \(targetChapter + 1)，页码 \(safeChapterPageIndex(targetChapter) + 1)")

        currentTOCFragment = targetFragment
        if let targetFragment {
            tocNavigationToken += 1
            pendingTOCNavigation = TOCNavigationRequest(
                chapterIndex: targetChapter,
                fragment: targetFragment,
                token: tocNavigationToken
            )
            DebugLogger.info("ReaderView: 应用初始 TOC fragment=\(targetFragment), token=\(tocNavigationToken)")
        } else {
            pendingTOCNavigation = nil
        }

        if location.textOffset != nil || location.searchText != nil {
            let textOffset = location.textOffset ?? 0
            highlightNavigationToken += 1
            pendingHighlightNavigation = HighlightNavigationRequest(
                chapterIndex: targetChapter,
                textOffset: textOffset,
                token: highlightNavigationToken,
                searchText: location.searchText
            )
            DebugLogger.info("[HighlightNav] applyInitialLocationIfAvailable: 已设置 pendingHighlightNavigation, token=\(highlightNavigationToken), textOffset=\(textOffset)")
        }

        return true
    }

    private func reportBookOpenMetric() {
        UsageMetricsReporter.shared.record(
            interface: UsageMetricsInterface.readerBookOpen,
            statusCode: 200,
            latencyMs: 0,
            requestBytes: 0,
            retryCount: 0,
            source: .reader
        )
    }

    private func reportChapterOpenMetric() {
        guard chapters.indices.contains(currentChapterIndex) else { return }
        UsageMetricsReporter.shared.record(
            interface: UsageMetricsInterface.readerChapterOpen,
            statusCode: 200,
            latencyMs: 0,
            requestBytes: 0,
            retryCount: 0,
            source: .reader
        )
        hasReportedInitialChapterOpenMetric = true
    }
    
    private func restoreReadingProgress() {
        guard let progress = book.readingProgress, !chapters.isEmpty else { return }
        ensurePageArrays()
        var restoredFromPosition = false

        if let positionJSON = progress.currentPosition,
           let data = positionJSON.data(using: .utf8),
           let positionData = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let savedPageIndex = intValue(from: positionData["pageIndex"]) {

            if let savedChapterIndex = intValue(from: positionData["chapterIndex"]),
               savedChapterIndex >= 0 && savedChapterIndex < chapters.count {
                currentChapterIndex = savedChapterIndex
                setChapterPageIndex(savedChapterIndex, savedPageIndex)
            } else {
                currentChapterIndex = min(max(Int(progress.currentPage), 0), chapters.count - 1)
                setChapterPageIndex(currentChapterIndex, savedPageIndex)
            }
            if let offset = intValue(from: positionData["textOffset"]) {
                readingAnchor = (currentChapterIndex, savedPageIndex, offset)
            }
            restoredFromPosition = true
        }

        if !restoredFromPosition {
            // Legacy imports once initialized currentPage as 1 with 0% progress.
            let legacyChapterIndex = Int(progress.currentPage)
            let shouldResetToStart = progress.progressPercentage <= 0.0001 && legacyChapterIndex > 0
            let fallbackChapterIndex = shouldResetToStart ? 0 : legacyChapterIndex
            currentChapterIndex = min(max(fallbackChapterIndex, 0), chapters.count - 1)
            setChapterPageIndex(currentChapterIndex, 0)
            if shouldResetToStart {
                DebugLogger.info("ReaderView: 检测到旧版初始进度数据，已回退到第一章")
            }
        }
    }
    
    private func saveReadingProgress() {
        guard !chapters.isEmpty else { return }
        
        // Create or update reading progress
        if book.readingProgress == nil {
            let progress = ReadingProgress(context: viewContext)
            progress.id = UUID()
            progress.createdAt = Date()
            progress.updatedAt = Date()
            progress.totalReadingTime = 0
            progress.detailedReadingTime = 0
            progress.skimmingReadingTime = 0
            progress.book = book
            book.readingProgress = progress
        }
        
        if let progress = book.readingProgress {
            progress.currentPage = Int32(currentChapterIndex)

            let totalBookPages = resolvedBookTotalPages()
            let currentGlobalPage = currentGlobalPageNumber(totalBookPages: totalBookPages)
            
            // Save the current page within chapter to currentPosition as JSON
            var positionData: [String: Any] = [
                "chapterIndex": currentChapterIndex,
                "pageIndex": safeChapterPageIndex(currentChapterIndex),
                "totalPages": safeChapterTotalPages(currentChapterIndex),
                "globalPage": currentGlobalPage,
                "bookTotalPages": totalBookPages
            ]
            if let anchor = readingAnchor, anchor.chapter == currentChapterIndex,
               anchor.page == safeChapterPageIndex(currentChapterIndex) {
                positionData["textOffset"] = anchor.offset
            }
            if let jsonData = try? JSONSerialization.data(withJSONObject: positionData),
               let jsonString = String(data: jsonData, encoding: .utf8) {
                progress.currentPosition = jsonString
            }
            
            // Calculate by absolute book page: current global page / total book pages
            progress.progressPercentage = min(1.0, Double(currentGlobalPage) / Double(max(totalBookPages, 1)))
            progress.lastReadAt = Date()
            progress.updatedAt = Date()
            
            // Update book's totalPages if needed
            let safeTotalBookPages = min(totalBookPages, Int(Int32.max))
            if book.totalPages != Int32(safeTotalBookPages) {
                book.totalPages = Int32(safeTotalBookPages)
            }
            
            // Update reading status based on progress
            if let libraryItem = book.libraryItem {
                // Update lastAccessedAt
                libraryItem.lastAccessedAt = Date()
                
                // If progress reaches 100%, mark as finished
                if isAtLastPageInBook() || progress.progressPercentage >= 0.99 {
                    if libraryItem.status != .finished {
                        libraryItem.status = .finished
                        DebugLogger.info("ReaderView: Book completed! Updated status to 'finished'")
                    }
                } else if libraryItem.status == .wantToRead || libraryItem.status == .paused {
                    // If still reading (not finished), ensure status is "reading"
                    libraryItem.status = .reading
                }
            }
            
            do {
                try viewContext.save()
#if DEBUG
                print("✅ Reading progress saved: Chapter \(currentChapterIndex), Page \(safeChapterPageIndex(currentChapterIndex)), GlobalPage \(currentGlobalPage)/\(totalBookPages), Progress: \(String(format: "%.1f%%", progress.progressPercentage * 100))")
#endif
            } catch {
#if DEBUG
                print("❌ Failed to save reading progress: \(error)")
#endif
            }
        }
    }
    
    // MARK: - Pagination helpers
    private func ensurePageArrays() {
        let targetCount = max(chapters.count, 1)
        if chapterPageIndices.count != targetCount {
            chapterPageIndices = resizedArray(chapterPageIndices, to: targetCount, fill: 0)
        }
        if chapterTotalPages.count != targetCount {
            chapterTotalPages = resizedArray(chapterTotalPages, to: targetCount, fill: 1)
        }
        if chapterPageCountsMeasured.count != targetCount {
            chapterPageCountsMeasured = resizedArray(chapterPageCountsMeasured, to: targetCount, fill: false)
        }
    }

    private func resizedArray<T>(_ source: [T], to targetCount: Int, fill: T) -> [T] {
        var resized = Array(repeating: fill, count: targetCount)
        let copyCount = min(source.count, targetCount)
        guard copyCount > 0 else { return resized }
        resized.replaceSubrange(0..<copyCount, with: source.prefix(copyCount))
        return resized
    }

    private func intValue(from any: Any?) -> Int? {
        if let value = any as? Int {
            return value
        }
        if let number = any as? NSNumber {
            return number.intValue
        }
        if let text = any as? String {
            return Int(text)
        }
        return nil
    }
    
    private func safeChapterPageIndex(_ index: Int) -> Int {
        ensurePageArrays()
        guard index >= 0 && index < chapterPageIndices.count else { return 0 }
        return chapterPageIndices[index]
    }
    
    private func setChapterPageIndex(_ index: Int, _ value: Int) {
        ensurePageArrays()
        guard index >= 0 && index < chapterPageIndices.count else { return }
        chapterPageIndices[index] = max(0, value)
    }
    
    private func storedChapterTotalPages(_ index: Int) -> Int {
        ensurePageArrays()
        guard index >= 0 && index < chapterTotalPages.count else { return 1 }
        return max(1, chapterTotalPages[index])
    }

    private func estimatedTotalPagesForUnmeasuredChapter(_ index: Int) -> Int {
        ensurePageArrays()
        guard index >= 0 && index < chapters.count else { return 1 }

        let chapterCount = max(chapters.count, 1)
        let fallbackTotalPages = max(Int(book.totalPages), chapterCount, 1)

        var measuredPages = 0
        var measuredCount = 0
        for chapterIndex in 0..<chapterCount where isChapterPageCountMeasured(chapterIndex) {
            measuredPages += storedChapterTotalPages(chapterIndex)
            measuredCount += 1
        }

        let remainingChapters = max(chapterCount - measuredCount, 1)
        let remainingPages = max(fallbackTotalPages - measuredPages, remainingChapters)
        let estimatedPerChapter = Int((Double(remainingPages) / Double(remainingChapters)).rounded())
        return max(1, estimatedPerChapter)
    }

    private func safeChapterTotalPages(_ index: Int) -> Int {
        ensurePageArrays()
        guard index >= 0 && index < chapterTotalPages.count else { return 1 }
        let storedTotal = storedChapterTotalPages(index)
        if isChapterPageCountMeasured(index) {
            return storedTotal
        }
        return max(storedTotal, estimatedTotalPagesForUnmeasuredChapter(index))
    }
    
    private func setChapterTotalPages(_ index: Int, _ value: Int) {
        ensurePageArrays()
        guard index >= 0 && index < chapterTotalPages.count else { return }
        chapterTotalPages[index] = max(1, value)
        chapterPageCountsMeasured[index] = true
        clampCurrentPage(index)
    }

    private func isChapterPageCountMeasured(_ index: Int) -> Bool {
        ensurePageArrays()
        guard index >= 0 && index < chapterPageCountsMeasured.count else { return false }
        return chapterPageCountsMeasured[index]
    }

    private func resolvedBookTotalPages() -> Int {
        ensurePageArrays()
        let chapterCount = max(chapters.count, 1)
        let fallbackTotalPages = max(Int(book.totalPages), 1)
        let fallbackPagesPerChapter = max(1, Int((Double(fallbackTotalPages) / Double(chapterCount)).rounded()))

        var measuredPages = 0
        var measuredCount = 0
        for index in 0..<chapterCount where isChapterPageCountMeasured(index) {
            measuredPages += safeChapterTotalPages(index)
            measuredCount += 1
        }

        if measuredCount == chapterCount {
            return max(measuredPages, 1)
        }

        let estimatedTotalPages = measuredPages + (chapterCount - measuredCount) * fallbackPagesPerChapter
        return max(fallbackTotalPages, estimatedTotalPages, 1)
    }

    private func currentGlobalPageNumber(totalBookPages: Int) -> Int {
        ensurePageArrays()
        let chapterCount = max(chapters.count, 1)
        let clampedChapterIndex = min(max(currentChapterIndex, 0), chapterCount - 1)
        let fallbackPagesPerChapter = max(1, Int((Double(totalBookPages) / Double(chapterCount)).rounded()))

        var pagesBeforeCurrentChapter = 0
        if clampedChapterIndex > 0 {
            for index in 0..<clampedChapterIndex {
                if isChapterPageCountMeasured(index) {
                    pagesBeforeCurrentChapter += safeChapterTotalPages(index)
                } else {
                    pagesBeforeCurrentChapter += fallbackPagesPerChapter
                }
            }
        }

        let currentPageInChapter = safeChapterPageIndex(clampedChapterIndex)
        let lastVisiblePage = min(safeChapterTotalPages(clampedChapterIndex),
                                  pageLayout.firstPage(containing: currentPageInChapter) + pageLayout.rawValue)
        let pageNumber = pagesBeforeCurrentChapter + lastVisiblePage
        return max(1, min(totalBookPages, pageNumber))
    }

    private func isAtLastPageInBook() -> Bool {
        ensurePageArrays()
        guard !chapters.isEmpty else { return false }

        let clampedChapterIndex = min(max(currentChapterIndex, 0), chapters.count - 1)
        guard clampedChapterIndex == chapters.count - 1 else { return false }

        let totalPagesInChapter = safeChapterTotalPages(clampedChapterIndex)
        let currentPageInChapter = safeChapterPageIndex(clampedChapterIndex)
        return pageLayout.firstPage(containing: currentPageInChapter) + pageLayout.rawValue >= totalPagesInChapter
    }
    
    @discardableResult
    private func nextPageOrChapter(source: PageTurnSource) -> Bool {
        turnPage(.next, source: source)
    }
    
    @discardableResult
    private func previousPageOrChapter(source: PageTurnSource) -> Bool {
        turnPage(.previous, source: source)
    }
    
    @discardableResult
    private func turnPage(
        _ direction: PageTurnDirection,
        source: PageTurnSource,
        clearSelection: Bool = true,
        allowWhenSelectionActive: Bool = false
    ) -> Bool {
        if selectedTextInfo != nil, !allowWhenSelectionActive {
            return false
        }
        ensurePageArrays()
        var didMove = false
        let startingChapter = currentChapterIndex
        
        // 在修改页码之前设置动画风格，确保 SwiftUI 在同一更新周期传递给 Coordinator
        pageTurnAnimationStyle = (source == .tap) ? .fade : .slide
        
        switch direction {
        case .next:
            let total = safeChapterTotalPages(currentChapterIndex)
            let next = pageLayout.firstPage(containing: safeChapterPageIndex(currentChapterIndex)) + pageLayout.rawValue
            if next < total {
                setChapterPageIndex(currentChapterIndex, next)
                didMove = true
            } else if currentChapterIndex < chapters.count - 1 {
                chapterToOpenAtEnd = nil
                currentChapterIndex += 1
                setChapterPageIndex(currentChapterIndex, 0)
                didMove = true
            }
        case .previous:
            let page = pageLayout.firstPage(containing: safeChapterPageIndex(currentChapterIndex))
            if page > 0 {
                setChapterPageIndex(currentChapterIndex, page - pageLayout.rawValue)
                didMove = true
            } else if currentChapterIndex > 0 {
                currentChapterIndex -= 1
                chapterToOpenAtEnd = currentChapterIndex
                let lastPage = safeChapterTotalPages(currentChapterIndex) - 1
                setChapterPageIndex(currentChapterIndex, pageLayout.firstPage(containing: lastPage))
                didMove = true
            }
        }
        
        guard didMove else {
            provideBoundaryFeedback(for: direction)
            return false
        }

        readAloud.stop()
        if source == .tap && showingToolbar {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.86)) {
                showingToolbar = false
            }
        }
        
        // The chapter-change observer also handles jumps from the table of contents.
        if currentChapterIndex == startingChapter { saveReadingProgress() }
        if clearSelection {
            selectedTextInfo = nil
        }
        provideTurnHaptic(for: source)
        return true
    }

    private func provideTurnHaptic(for source: PageTurnSource) {
        switch source {
        case .tap:
            let feedback = UIImpactFeedbackGenerator(style: .soft)
            feedback.impactOccurred(intensity: 0.35)
        case .swipe:
            let feedback = UIImpactFeedbackGenerator(style: .light)
            feedback.impactOccurred(intensity: 0.4)
        }
    }

    private func provideBoundaryFeedback(for direction: PageTurnDirection) {
        let feedback = UINotificationFeedbackGenerator()
        feedback.notificationOccurred(.warning)
        let key = direction == .next ? "reader.page_turn.reached_end" : "reader.page_turn.reached_start"
        showHint(NSLocalizedString(key, comment: ""))
    }
    
    // MARK: - Reading Time Tracking
    
    private func startReadingSession() {
        readingStartTime = Date()
        isActivelyReading = true
        syncLiveActivityReadingProgressIfNeeded(reason: "startReadingSession")
        
        // Update reading status to "reading" when user starts reading
        if let libraryItem = book.libraryItem {
            // Only update from "want to read" or "paused" to "reading"
            if libraryItem.status == .wantToRead || libraryItem.status == .paused {
                libraryItem.status = .reading
                libraryItem.lastAccessedAt = Date()
                
                do {
                    try viewContext.save()
                    DebugLogger.info("ReaderView: Updated status to 'reading'")
                } catch {
                    DebugLogger.error("ReaderView: Failed to update reading status: \(error)")
                }
            }
        }
    }
    
    private func endReadingSession() {
        updateReadingTime()
        readingStartTime = nil
        isActivelyReading = false
        syncLiveActivityReadingProgressIfNeeded(reason: "endReadingSession")
    }
    
    private func pauseReadingSession() {
        updateReadingTime()
        readingStartTime = nil
        isActivelyReading = false
        syncLiveActivityReadingProgressIfNeeded(reason: "pauseReadingSession")
    }
    
    private func resumeReadingSession() {
        readingStartTime = Date()
        isActivelyReading = true
        syncLiveActivityReadingProgressIfNeeded(reason: "resumeReadingSession")
    }
    
    private func updateReadingTime(resetStartTime: Bool = false) {
        guard let startTime = readingStartTime, isActivelyReading else { return }
        
        let now = Date()
        let timeElapsed = now.timeIntervalSince(startTime)
        
        // Only count if the reading session is meaningful (more than 1 second)
        guard timeElapsed > 1 else { return }
        let elapsedSeconds = Int(timeElapsed.rounded(.down))
        guard elapsedSeconds > 0 else { return }
        
        // Create or get reading progress
        if book.readingProgress == nil {
            let progress = ReadingProgress(context: viewContext)
            progress.id = UUID()
            progress.currentPage = Int32(currentChapterIndex)
            progress.progressPercentage = 0
            progress.createdAt = Date()
            progress.updatedAt = Date()
            progress.totalReadingTime = 0
            progress.detailedReadingTime = 0
            progress.skimmingReadingTime = 0
            progress.book = book
            book.readingProgress = progress
        }
        
        if let progress = book.readingProgress {
            progress.recordReadingTime(elapsedSeconds, endingAt: now, mode: .detailed)
            
            do {
                try viewContext.save()
                ReadingDailyStatsStore.shared.addReadingSeconds(elapsedSeconds, endingAt: now)
                syncLiveActivityReadingProgressIfNeeded(reason: "updateReadingTime")
            } catch {
#if DEBUG
                print("Failed to save reading time: \(error)")
#endif
            }
        }

        if resetStartTime {
            readingStartTime = now
        }
    }
    
    private func handleScenePhaseChange(_ phase: ScenePhase) {
        switch phase {
        case .active:
            if didEnterBackgroundWhileVisible {
                didEnterBackgroundWhileVisible = false
                reloadCurrentChapterIfNeeded(reason: "scenePhase.active")
                readAloud.restoreReadingPosition()
            }
            // Resume tracking when app becomes active
            if !isActivelyReading {
                resumeReadingSession()
            }
        case .inactive:
            // Save reading progress and pause tracking when app becomes inactive
            saveReadingProgress()
            if isActivelyReading {
                pauseReadingSession()
            }
        case .background:
            didEnterBackgroundWhileVisible = true
            // Save reading progress and reading time when app goes to background
            saveReadingProgress()
            if isActivelyReading {
                pauseReadingSession()
            }
        @unknown default:
            break
        }
    }

    private func reloadCurrentChapterIfNeeded(reason: String) {
        guard !isLoading else { return }
        guard chapters.indices.contains(currentChapterIndex) else { return }
        readerReloadToken += 1
        DebugLogger.info(
            "ReaderView: 强制刷新当前章节 WebView，reason=\(reason), " +
            "chapter=\(currentChapterIndex + 1), page=\(safeChapterPageIndex(currentChapterIndex) + 1), " +
            "reloadToken=\(readerReloadToken)"
        )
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

    private func syncLiveActivityReadingProgressIfNeeded(reason: String) {
        let minutesReadToday = currentLiveActivityMinutesReadToday()
        guard minutesReadToday != lastPublishedLiveActivityMinute else {
            return
        }
        lastPublishedLiveActivityMinute = minutesReadToday
        DebugLogger.info(
            "[LiveActivityFlow] Syncing Live Activity reading progress from ReaderView. " +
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

    private func clampCurrentPage(_ index: Int) {
        let total = safeChapterTotalPages(index)
        let page = safeChapterPageIndex(index)
        if total == 0 {
            setChapterTotalPages(index, 1)
            setChapterPageIndex(index, 0)
        } else if page >= total {
            setChapterPageIndex(index, max(0, total - 1))
        }
    }
    
    // MARK: - 滑动手势处理
    private func handleNavigationTap(at location: CGPoint, geometry: GeometryProxy) {
        if singleTurn.isAnimating || shouldIgnoreNavigationTap() {
            return
        }
        guard selectedTextInfo == nil else { return }

        let width = max(geometry.size.width, 1)
        let normalizedX = location.x / width

        // 边缘点击（翻页）：立即执行，零延迟，最大化响应速度
        if normalizedX < tapNavigationEdgeRatio {
            pendingTapWorkItem?.cancel()
            pendingTapWorkItem = nil
            _ = previousPageOrChapter(source: .tap)
            return
        } else if normalizedX > (1 - tapNavigationEdgeRatio) {
            pendingTapWorkItem?.cancel()
            pendingTapWorkItem = nil
            _ = nextPageOrChapter(source: .tap)
            return
        }

        // 中间区域（工具栏切换）：保留双击检测防止误触
        let doubleTapInterval: TimeInterval = 0.18
        let now = Date()
        if let lastTap = lastNavigationTapTime, now.timeIntervalSince(lastTap) < doubleTapInterval {
            pendingTapWorkItem?.cancel()
            pendingTapWorkItem = nil
            lastNavigationTapTime = nil
            return
        }

        lastNavigationTapTime = now
        pendingTapWorkItem?.cancel()
        let workItem = DispatchWorkItem {
            if self.shouldIgnoreNavigationTap() { return }
            self.handleTap()
        }
        pendingTapWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + doubleTapInterval, execute: workItem)
    }

    private func suppressNavigationForWebContentTap() {
        lastWebContentTapTime = Date()
        pendingTapWorkItem?.cancel()
        pendingTapWorkItem = nil
        lastNavigationTapTime = nil
    }

    private func shouldIgnoreNavigationTap() -> Bool {
        if let lastWebTap = lastWebContentTapTime, Date().timeIntervalSince(lastWebTap) < 0.5 {
            return true
        }
        return shouldIgnoreNavigationGesture()
    }

    private func shouldIgnoreNavigationGesture() -> Bool {
        if activeHighlight != nil {
            return true
        }
        if let lastSelectionInteractionTime,
           Date().timeIntervalSince(lastSelectionInteractionTime) < 0.45 {
            return true
        }
        return false
    }
    
    private enum ReadingDrag {
        case horizontal, vertical, selection

        init?(translation: CGSize) {
            let x = abs(translation.width)
            let y = abs(translation.height)
            if x >= 10 && x >= y * 1.25 {
                self = .horizontal
            } else if y >= 10 && y >= x * 1.25 {
                self = .vertical
            } else {
                return nil
            }
        }
    }

    private func readingGesture(in geometry: GeometryProxy) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .updating($readingDrag) { value, drag, _ in
                if selectedTextInfo != nil || isSelectionInputSessionActive {
                    drag = .selection
                } else if drag == nil {
                    drag = ReadingDrag(translation: value.translation)
                }
            }
            .onChanged { value in
                guard selectedTextInfo == nil, !isSelectionInputSessionActive else { return }
                pendingTapWorkItem?.cancel()
                let drag = readingDrag ?? ReadingDrag(translation: value.translation)
                if drag == .horizontal && !isAnimatingSpreadTurn && !singleTurn.isAnimating && !shouldIgnoreNavigationGesture() {
                    updatePageDrag(value.translation.width, pageWidth: geometry.size.width)
                }
            }
            .onEnded { value in
                defer { touchStartedOnWebAction = false }
                let translation = value.translation
                let drag = readingDrag ?? ReadingDrag(translation: translation)
                guard selectedTextInfo == nil, !isSelectionInputSessionActive,
                      !shouldIgnoreNavigationGesture() else {
                    animateBackToOriginalPosition()
                    return
                }

                switch drag {
                case .horizontal:
                    finishPageDrag(
                        translation: translation,
                        velocity: value.velocity.width,
                        pageWidth: geometry.size.width
                    )
                case .vertical:
                    if translation.height >= 32 && ReadingDrag(translation: translation) == .vertical {
                        showingToolbar = true
                    }
                case nil:
                    // WebKit delivers the click after touchend. Only reserve taps, never swipes.
                    if !touchStartedOnWebAction && abs(translation.width) < 10 && abs(translation.height) < 10 {
                        handleNavigationTap(at: value.startLocation, geometry: geometry)
                    }
                case .selection:
                    break
                }
            }
    }

    private func updatePageDrag(_ distance: CGFloat, pageWidth: CGFloat) {
        if showingToolbar {
            withAnimation(.easeOut(duration: 0.15)) {
                showingToolbar = false
            }
        }

        if pageLayout == .single {
            guard !reduceMotion, isChapterPageCountMeasured(currentChapterIndex) else { return }
            let atBoundary = distance > 0 ? !canNavigateToPreviousPage() : !canNavigateToNextPage()
            singleTurn.drag(
                atBoundary ? rubberBandClamp(distance, limit: 55) : distance,
                page: safeChapterPageIndex(currentChapterIndex),
                total: safeChapterTotalPages(currentChapterIndex)
            )
            return
        }

        let maxOffset = pageWidth * 0.4
        let rawOffset = distance * 0.65
        if rawOffset > 0 && !canNavigateToPreviousPage() {
            spreadDragOffset = rubberBandClamp(rawOffset, limit: 60)
        } else if rawOffset < 0 && !canNavigateToNextPage() {
            spreadDragOffset = rubberBandClamp(rawOffset, limit: 60)
        } else {
            spreadDragOffset = max(-maxOffset, min(maxOffset, rawOffset))
        }
    }

    private func rubberBandClamp(_ offset: CGFloat, limit: CGFloat) -> CGFloat {
        let absOffset = abs(offset)
        let sign: CGFloat = offset >= 0 ? 1.0 : -1.0
        let damped = limit * (1 - exp(-absOffset / limit))
        return sign * damped
    }
    
    private func finishPageDrag(translation: CGSize, velocity: CGFloat, pageWidth: CGFloat) {
        guard !isAnimatingSpreadTurn, !singleTurn.isAnimating else { return }
        let forward = translation.width < 0
        let speed = forward ? -velocity : velocity
        let canTurn = forward ? canNavigateToNextPage() : canNavigateToPreviousPage()
        let horizontal = abs(translation.width) > abs(translation.height)
        let distance = abs(translation.width)

        if pageLayout == .single {
            // Returning the finger toward the starting edge cancels a long drag.
            let reversing = speed < -320
            let crossedThreshold = distance > pageWidth * 0.18 || speed > 400
            guard horizontal, canTurn, !reversing, crossedThreshold else {
                singleTurn.settle(direction: 0, velocity: velocity)
                return
            }
            let direction: PageTurnDirection = forward ? .next : .previous
            if reduceMotion {
                turnPage(direction, source: .swipe)
            } else {
                singleTurn.settle(direction: forward ? -1 : 1, velocity: velocity) {
                    turnPage(direction, source: .swipe)
                }
            }
            return
        }

        guard horizontal, canTurn, distance > pageWidth * 0.12 || abs(velocity) > 600 else {
            animateBackToOriginalPosition()
            return
        }
        if let lastSpreadTurnTime,
           Date().timeIntervalSince(lastSpreadTurnTime) < 0.36 {
            animateBackToOriginalPosition()
            return
        }

        let outgoingChapter = currentChapterIndex
        guard turnPage(forward ? .next : .previous, source: .swipe) else {
            animateBackToOriginalPosition()
            return
        }

        // The old WebKit view is still on screen until SwiftUI applies this state change.
        let chapter = chapters[currentChapterIndex]
        let page = outgoingChapter == currentChapterIndex ? safeChapterPageIndex(currentChapterIndex) : nil
        spreadTurn.cover(chapter: readerContentID(for: chapter), page: page, forward: forward)
        lastSpreadTurnTime = Date()
        isAnimatingSpreadTurn = true

        withAnimation(.spring(response: 0.28, dampingFraction: 0.92, blendDuration: 0)) {
            spreadDragOffset = 0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            self.isAnimatingSpreadTurn = false
        }
    }

    private func animateBackToOriginalPosition() {
        if pageLayout == .single {
            singleTurn.settle(direction: 0, velocity: 0)
            return
        }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
            spreadDragOffset = 0
        }
    }
    
    private func canNavigateToNextPage() -> Bool {
        ensurePageArrays()
        let total = safeChapterTotalPages(currentChapterIndex)
        let page = safeChapterPageIndex(currentChapterIndex)
        return pageLayout.firstPage(containing: page) + pageLayout.rawValue < total || currentChapterIndex < chapters.count - 1
    }
    
    private func canNavigateToPreviousPage() -> Bool {
        ensurePageArrays()
        let page = safeChapterPageIndex(currentChapterIndex)
        return pageLayout.firstPage(containing: page) > 0 || currentChapterIndex > 0
    }

    private enum PageTurnSource {
        case tap
        case swipe
    }
    
    private enum PageTurnDirection {
        case next
        case previous
    }
}

private struct SelectionAnchor: Codable {
    let chapterIndex: Int
    let pageIndex: Int
    let offset: Int
}

private struct TOCNavigationRequest: Equatable {
    let chapterIndex: Int
    let fragment: String?
    let token: Int
}

private struct ReaderLinkNavigationTarget: Equatable {
    let href: String
    let sourceChapterIndex: Int
    let destinationChapterIndex: Int?
    let fragment: String?
    let externalURL: URL?
}

private struct ReaderLinkPreviewPayload: Identifiable, Equatable {
    let id = UUID()
    let target: ReaderLinkNavigationTarget
    let chapterTitle: String?
    let chapterHTMLContent: String?
}

private struct SelectionToolbarHeightPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private struct HighlightNavigationRequest: Equatable {
    let chapterIndex: Int
    let textOffset: Int
    let token: Int
    var searchText: String?
}

private struct LinkTargetPreviewSheet: View {
    let payload: ReaderLinkPreviewPayload
    var onNavigate: (ReaderLinkNavigationTarget) -> Void
    var onStay: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    private var isExternal: Bool {
        payload.target.externalURL != nil
    }

    private var actionTitle: String {
        if isExternal {
            return NSLocalizedString("reader.link.preview.open_external", comment: "")
        }
        return NSLocalizedString("reader.link.preview.open_target", comment: "")
    }

    private var navigationTitleText: String {
        if isExternal {
            return NSLocalizedString("reader.link.preview.title.external", comment: "")
        }
        return NSLocalizedString("reader.link.preview.title", comment: "")
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let htmlContent = payload.chapterHTMLContent {
                    LinkTargetPreviewWebView(
                        htmlContent: htmlContent,
                        fragment: payload.target.fragment,
                        isDarkMode: colorScheme == .dark
                    )
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "safari")
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundColor(LanReadColors.secondary)
                        Text(NSLocalizedString("reader.link.preview.external_unavailable", comment: ""))
                            .font(.system(size: 15))
                            .foregroundColor(LanReadColors.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(LanReadColors.paper)
                }

                VStack(spacing: 10) {
                    Button(actionTitle) {
                        onNavigate(payload.target)
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(LanReadColors.paper)
                    .tint(LanReadColors.accent)
                    .controlSize(.large)
                    .frame(maxWidth: .infinity)

                    Button(NSLocalizedString("reader.link.preview.stay", comment: "")) {
                        onStay()
                        dismiss()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(LanReadColors.surface)
            }
            .lanReadPage()
            .navigationTitle(navigationTitleText)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(NSLocalizedString("common.done", comment: "")) {
                        onStay()
                        dismiss()
                    }
                }
            }
        }
        #if os(iOS)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        #endif
    }
}

private struct LinkTargetPreviewWebView: UIViewRepresentable {
    let htmlContent: String
    let fragment: String?
    let isDarkMode: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(fragment: fragment)
    }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero, configuration: ReaderContentPolicy.configuration())
        webView.allowsLinkPreview = false
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.scrollView.alwaysBounceVertical = true
        webView.scrollView.alwaysBounceHorizontal = false
        webView.scrollView.showsHorizontalScrollIndicator = false
        webView.scrollView.showsVerticalScrollIndicator = true
        webView.loadHTMLString(wrappedHTML, baseURL: nil)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.fragment = fragment
        context.coordinator.didAttemptInitialScroll = false
        webView.loadHTMLString(wrappedHTML, baseURL: nil)
    }

    private var wrappedHTML: String {
        let backgroundColor = LanReadColors.css(LanReadColors.paper, isDark: isDarkMode)
        let textColor = LanReadColors.css(LanReadColors.ink, isDark: isDarkMode)
        let linkColor = LanReadColors.css(LanReadColors.accent, isDark: isDarkMode)
        let targetHighlight = LanReadColors.css(LanReadColors.selection, isDark: isDarkMode)

        return """
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="UTF-8">
            \(ReaderContentPolicy.meta)
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <style>
                html, body {
                    margin: 0;
                    padding: 0;
                    background: \(backgroundColor);
                    color: \(textColor);
                    font-family: -apple-system, BlinkMacSystemFont, 'PingFang SC', 'Hiragino Sans GB', sans-serif;
                    font-size: 17px;
                    line-height: 1.65;
                }
                body {
                    padding: 16px 16px 22px;
                }
                a {
                    color: \(linkColor);
                    text-decoration: none;
                }
                .reader-preview-target {
                    background: \(targetHighlight);
                    border-radius: 8px;
                    padding: 2px 4px;
                    box-decoration-break: clone;
                    -webkit-box-decoration-break: clone;
                }
                img, svg {
                    max-width: 100%;
                    height: auto;
                }
            </style>
        </head>
        <body>
            \(htmlContent)
        </body>
        </html>
        """
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var fragment: String?
        var didAttemptInitialScroll = false

        init(fragment: String?) {
            self.fragment = fragment
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            return ReaderContentPolicy.navigation(to: navigationAction.request.url)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            guard !didAttemptInitialScroll else { return }
            didAttemptInitialScroll = true

            guard let fragment,
                  !fragment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                return
            }

            let escaped = fragment
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"")
                .replacingOccurrences(of: "\n", with: "\\n")
                .replacingOccurrences(of: "\r", with: "\\r")

            let js = """
            (function() {
                var key = "\(escaped)";
                function findTarget(input) {
                    if (!input) { return null; }
                    return document.getElementById(input) || document.getElementsByName(input)[0] || null;
                }
                var target = findTarget(key);
                if (!target) {
                    try { target = findTarget(decodeURIComponent(key)); } catch (e) {}
                }
                if (!target) { return false; }
                try { target.classList.add('reader-preview-target'); } catch (e) {}
                target.scrollIntoView({ behavior: 'auto', block: 'center' });
                return true;
            })();
            """
            webView.evaluateJavaScript(js, completionHandler: nil)
        }
    }
}

struct TableOfContentsView: View {
    let tocItems: [TOCItem]
    let chapters: [Chapter]
    @Binding var currentChapterIndex: Int
    @Binding var currentTOCFragment: String?
    var onSelectTOCItem: ((Int, String?) -> Void)?
    @Environment(\.dismiss) private var dismiss
    
    private struct DisplayItem: Identifiable {
        let id: Int
        let title: String
        let chapterIndex: Int
        let level: Int
        let fragment: String?
    }

    private func normalizedFragment(_ fragment: String?) -> String? {
        guard let fragment else { return nil }
        let cleaned = fragment.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return nil }
        return cleaned.hasPrefix("#") ? String(cleaned.dropFirst()) : cleaned
    }
    
    private var displayItems: [DisplayItem] {
        if !tocItems.isEmpty {
            return tocItems.enumerated().map { index, item in
                DisplayItem(
                    id: index,
                    title: item.title,
                    chapterIndex: item.chapterIndex,
                    level: item.level,
                    fragment: item.fragment
                )
            }
        }
        
        return chapters.enumerated().map { index, chapter in
            DisplayItem(id: index, title: chapter.title, chapterIndex: index, level: 0, fragment: nil)
        }
    }

    private var primaryItemIDByChapter: [Int: Int] {
        var preferred: [Int: Int] = [:]
        var fallback: [Int: Int] = [:]

        for item in displayItems {
            if fallback[item.chapterIndex] == nil {
                fallback[item.chapterIndex] = item.id
            }
            if preferred[item.chapterIndex] == nil, normalizedFragment(item.fragment) == nil {
                preferred[item.chapterIndex] = item.id
            }
        }

        for (chapterIndex, fallbackID) in fallback where preferred[chapterIndex] == nil {
            preferred[chapterIndex] = fallbackID
        }

        return preferred
    }

    private var currentDisplayItemID: Int? {
        if let activeFragment = normalizedFragment(currentTOCFragment) {
            if let matchedID = displayItems.first(where: {
                $0.chapterIndex == currentChapterIndex &&
                normalizedFragment($0.fragment) == activeFragment
            })?.id {
                return matchedID
            }
        }
        return primaryItemIDByChapter[currentChapterIndex]
    }

    private func isCurrent(_ item: DisplayItem) -> Bool {
        item.id == currentDisplayItemID
    }
    
    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                List {
                    ForEach(displayItems) { item in
                        Button(action: {
                            let fragment = normalizedFragment(item.fragment)
                            if let onSelectTOCItem {
                                onSelectTOCItem(item.chapterIndex, fragment)
                            } else {
                                currentChapterIndex = item.chapterIndex
                                currentTOCFragment = fragment
                            }
                            dismiss()
                        }) {
                            HStack(spacing: 12) {
                                // Chapter number indicator
                                ZStack {
                                    Circle()
                                        .fill(isCurrent(item) ? LanReadColors.accent : LanReadColors.selection)
                                        .frame(width: 36, height: 36)
                                    
                                    Text("\(item.id + 1)")
                                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                                        .foregroundColor(isCurrent(item) ? LanReadColors.paper : LanReadColors.secondary)
                                }
                                
                                // Chapter title
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.title)
                                        .font(.system(size: 16, weight: .medium, design: .serif))
                                        .foregroundColor(LanReadColors.ink)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                    
                                    if isCurrent(item) {
                                        Text(NSLocalizedString("reader.current_chapter", comment: ""))
                                            .font(.system(size: 12, weight: .medium, design: .rounded))
                                            .foregroundColor(LanReadColors.accent)
                                    }
                                }
                                
                                Spacer()
                                
                                if isCurrent(item) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 20))
                                        .foregroundColor(LanReadColors.accent)
                                }
                            }
                            .padding(.vertical, 8)
                            .padding(.leading, CGFloat(item.level) * 16)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .listRowBackground(LanReadColors.surface)
                        .id(item.id)
                    }
                }
                .scrollContentBackground(.hidden)
                .listStyle(.insetGrouped)
                .onAppear {
                    // Scroll to current chapter
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        scrollToCurrent(in: proxy)
                    }
                }
            }
            .lanReadPage()
            .navigationTitle(NSLocalizedString("reader.toc.title", comment: ""))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { dismiss() }) {
                        Text(NSLocalizedString("common.done", comment: ""))
                            .font(.system(.body, design: .rounded))
                            .fontWeight(.medium)
                    }
                }
            }
        }
    }
    
    private func scrollToCurrent(in proxy: ScrollViewProxy) {
        guard let targetID = currentDisplayItemID else { return }
        withAnimation {
            proxy.scrollTo(targetID, anchor: .center)
        }
    }
}

struct ReaderSettingsView: View {
    @StateObject private var appSettings = AppSettings.shared
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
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
                        .pickerStyle(SegmentedPickerStyle())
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
                
                Section(NSLocalizedString("settings.theme.title", comment: "")) {
                    Picker(NSLocalizedString("settings.theme.title", comment: ""), selection: $appSettings.theme) {
                        ForEach(AppTheme.allCases, id: \.rawValue) { theme in
                            Text(theme.displayName).tag(theme)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
                .listRowBackground(LanReadColors.surface)
            }
            .lanReadList()
            .navigationTitle(NSLocalizedString("reading.settings.title", comment: ""))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { dismiss() }) {
                        Text(NSLocalizedString("common.done", comment: ""))
                            .font(.system(.body, design: .rounded))
                            .fontWeight(.medium)
                    }
                }
                #else
                ToolbarItem(placement: .primaryAction) {
                    Button(action: { dismiss() }) {
                        Text(NSLocalizedString("common.done", comment: ""))
                            .font(.system(.body, design: .rounded))
                            .fontWeight(.medium)
                    }
                }
                #endif
            }
        }
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let book = Book(context: context)
    book.id = UUID()
    book.title = "示例书籍"
    book.filePath = "/dev/null"
    book.fileFormat = "txt"
    book.fileSize = 0
    book.checksum = UUID().uuidString
    book.totalPages = 1
    book.createdAt = Date()
    book.updatedAt = Date()
    return ReaderView(book: book)
        .environment(\.managedObjectContext, context)
}

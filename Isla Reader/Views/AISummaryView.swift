//
//  AISummaryView.swift
//  LanRead
//
//  Created by AI Assistant on 2025/1/20.
//

import CoreData
import SwiftUI

struct AISummaryView: View {
    @ObservedObject var book: Book
    let onOpenSkimmingMode: (() -> Void)?
    @StateObject private var summaryService = AISummaryService.shared
    @StateObject private var appSettings = AppSettings.shared
    @State private var showingSummary = false
    @State private var requiresAccess = false
    @State private var isFirstOpen = true
    @State private var navigateToSkimmingMode = false
    @State private var publication: PublishedReadingGuide?
    @Environment(\.managedObjectContext) private var viewContext
    
    private var savedGuide: BookSummary? {
        summaryService.cachedSummary(for: book, includingOutdated: true)
    }

    init(
        book: Book,
        onOpenSkimmingMode: (() -> Void)? = nil
    ) {
        self.book = book
        self.onOpenSkimmingMode = onOpenSkimmingMode
    }
    
    var body: some View {
        VStack(spacing: 0) {
            if showingSummary || savedGuide != nil {
                summaryContent
                    .transition(.opacity.combined(with: .move(edge: .top)))
            } else {
                Text(NSLocalizedString("common.loading", comment: "Loading"))
                    .foregroundColor(LanReadColors.secondary)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if savedGuide != nil {
                skimmingModeEntry
            }
        }
        .lanReadPage()
        .navigationDestination(isPresented: $navigateToSkimmingMode) {
            SkimmingModeView(book: book)
                .navigationBarHidden(true)
        }
        .achievementCelebrationHost(priority: 10)
        .onAppear {
            DebugLogger.info("AISummaryView: onAppear触发")
            DebugLogger.info("AISummaryView: 书籍标题 = \(book.displayTitle)")
            DebugLogger.info("AISummaryView: isFirstOpen = \(isFirstOpen)")
            DebugLogger.info("AISummaryView: showingSummary = \(showingSummary)")
            
            if isFirstOpen {
                DebugLogger.info("AISummaryView: 首次打开，调用checkAndGenerateSummary")
                reportSummaryOpenMetric()
                checkAndGenerateSummary()
                isFirstOpen = false
            } else {
                DebugLogger.info("AISummaryView: 非首次打开，跳过")
            }
        }
        .task(id: book.checksum) {
            if book.fileFormat == PublishedReadingGuide.fileFormat,
               let file = BookFileLocator.resolveFileURL(from: book.filePath)?.url {
                publication = try? PublishedReadingGuide.read(from: file)
            }
        }
        .onDisappear {
            guard !FreeGuidePolicy.isPermanentlyFree(book) else { return }
            BannerAdPreloadManager.shared.preloadSummaryBannerIfNeeded(trigger: "summary_view_on_disappear")
        }
    }

    private func reportSummaryOpenMetric() {
        UsageMetricsReporter.shared.record(
            interface: UsageMetricsInterface.readerSummaryOpen,
            statusCode: 200,
            latencyMs: 0,
            requestBytes: 0,
            retryCount: 0,
            source: .reader
        )
    }
    
    private var skimmingModeEntry: some View {
        Button(action: openSkimmingMode) {
            HStack(spacing: 10) {
                Image(systemName: "bolt.horizontal.circle.fill")
                    .font(.headline)
                Text(NSLocalizedString("skimming.mode_badge", comment: "Skimming Mode"))
                    .font(.headline)
                    .fontWeight(.semibold)
                Spacer()
                Image(systemName: "arrow.left")
                    .font(.subheadline)
            }
            .foregroundColor(LanReadColors.paper)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(LanReadColors.accent)
            .cornerRadius(12)
            .shadow(color: .black.opacity(0.15), radius: 6, x: 0, y: 2)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background(LanReadColors.surface)
    }
    
    private var summaryContent: some View {
        VStack(spacing: 0) {
            // 摘要头部
            summaryHeader
            
            if !FreeGuidePolicy.isPermanentlyFree(book) {
                ReadingAdBanner(placement: .summary)
            }
            
            // 摘要内容
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let publication {
                        VStack(alignment: .leading, spacing: 4) {
                            if let basis = publication.basis, ["source", "contents", "model"].contains(basis) {
                                Text(LocalizedStringKey("recommendations.basis." + basis))
                            }
                        }
                        .font(.footnote)
                        .foregroundStyle(LanReadColors.secondary)
                    }
                    contentBodyView
                    if book.fileFormat == PublishedReadingGuide.fileFormat {
                        GuideRightsNotice(rights: GuideRights(
                            copy: BooklistCopy(language: appSettings.language),
                            title: publication?.title ?? book.displayTitle, author: book.author,
                            workID: publication?.workID ?? FreeGuidePolicy.workID(for: book), language: publication?.language ?? book.language,
                            read: "overview", summary: publication?.summary ?? book.aiSummary
                        ))
                    }
                }
                .padding()
            }
            .background(LanReadColors.surface)
        }
        .background(LanReadColors.surface)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        .padding()
    }

    @ViewBuilder
    private var contentBodyView: some View {
        if let savedGuide {
            let workID = publication?.workID ?? FreeGuidePolicy.workID(for: book)
            summaryTextView(text: FreeGuidePolicy.overview(savedGuide.summary, workID: workID),
                            keyPoints: savedGuide.keyPoints)
        } else if requiresAccess {
            OnlineAIAccessView(onContinue: checkAndGenerateSummary)
        } else if summaryService.isGenerating {
            generatingView
                .onAppear {
                    DebugLogger.info("AISummaryView: 显示生成中视图")
                }
        } else if let error = summaryService.error {
            errorView(error)
                .onAppear {
                    DebugLogger.error("AISummaryView: 显示错误视图 - \(error)")
                }
        } else {
            Text(NSLocalizedString("ai.summary.no_content", comment: "No content to display"))
                .foregroundColor(LanReadColors.secondary)
                .onAppear {
                    DebugLogger.warning("AISummaryView: 没有内容显示")
                }
        }
    }
    
    private var summaryHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Image(systemName: "brain.head.profile")
                        .foregroundColor(LanReadColors.accent)
                        .font(.title2)
                    
                    Text(NSLocalizedString(book.fileFormat == PublishedReadingGuide.fileFormat ? "recommendations.overview" : "ai.summary.title", comment: "Reading guide"))
                        .font(.headline)
                        .fontWeight(.semibold)
                }
                
                Text(NSLocalizedString("ai.summary.subtitle", comment: "Quickly understand book content"))
                    .font(.caption)
                    .foregroundColor(LanReadColors.secondary)
            }
            
            Spacer()
            
            NavigationLink(destination: ReaderView(book: book)) {
                HStack(spacing: 6) {
                    Image(systemName: "book.fill")
                        .font(.subheadline)
                    Text(NSLocalizedString(book.fileFormat == PublishedReadingGuide.fileFormat ? "recommendations.ready_badge" : "ai.summary.start_reading", comment: "Start reading"))
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
                .foregroundColor(LanReadColors.paper)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(LanReadColors.accent)
                .cornerRadius(10)
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityIdentifier("ai.summary.start_reading")
        }
        .padding()
        .background(LanReadColors.selection)
    }
    
    private var generatingView: some View {
        VStack(spacing: 16) {
            HStack {
                ProgressView(value: summaryService.generationProgress)
                    .progressViewStyle(LinearProgressViewStyle(tint: LanReadColors.accent))
                
                Text("\(Int(summaryService.generationProgress * 100))%")
                    .font(.caption)
                    .foregroundColor(LanReadColors.secondary)
                    .frame(width: 40)
            }
            
            if !summaryService.currentSummary.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text(NSLocalizedString("ai.summary.generating", comment: "Generating summary..."))
                        .font(.subheadline)
                        .foregroundColor(LanReadColors.secondary)
                    
                    MarkdownText(summaryService.currentSummary, lineSpacing: 4)
                        .animation(.easeInOut, value: summaryService.currentSummary)
                }
            } else {
                VStack(spacing: 8) {
                    ProgressView()
                        .scaleEffect(1.2)
                    
                    Text(NSLocalizedString("ai.summary.analyzing", comment: "Analyzing book content..."))
                        .font(.subheadline)
                        .foregroundColor(LanReadColors.secondary)
                }
            }
            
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
    }
    
    private func summaryTextView(text: String, keyPoints: [String]) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // 主要摘要
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "doc.text")
                        .foregroundColor(LanReadColors.accent)
                    Text(NSLocalizedString("ai.summary.content_summary", comment: "Content Summary"))
                        .font(.headline)
                        .fontWeight(.medium)
                }
                
                MarkdownText(text, lineSpacing: 6)
            }
            
            // 关键要点
            if !keyPoints.isEmpty {
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "list.bullet")
                            .foregroundColor(LanReadColors.accent)
                        Text(NSLocalizedString("ai.summary.key_points", comment: "Key Points"))
                            .font(.headline)
                            .fontWeight(.medium)
                    }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(keyPoints.enumerated()), id: \.offset) { index, point in
                            HStack(alignment: .top, spacing: 8) {
                                Text("•")
                                    .foregroundColor(LanReadColors.accent)
                                    .fontWeight(.bold)
                                
                                Text(point)
                                    .font(.body)
                                    .lineSpacing(4)
                                    .fixedSize(horizontal: false, vertical: true)
                                
                                Spacer()
                            }
                        }
                    }
                }
            }
            
            // 生成时间和免责声明
            HStack {
                // AI 免责声明
                HStack(spacing: 4) {
                    Image(systemName: "info.circle")
                        .font(.caption2)
                    Text(NSLocalizedString("ai.disclaimer", comment: "AI disclaimer"))
                        .font(.caption2)
                }
                .foregroundColor(LanReadColors.secondary)
                
                Spacer()
                
                // 生成时间
                if book.fileFormat != PublishedReadingGuide.fileFormat, let generatedAt = book.aiSummaryGeneratedAt {
                    Text("\(NSLocalizedString("ai.summary.generated_at", comment: "Generated on")) \(formatDate(generatedAt))")
                        .font(.caption2)
                        .foregroundColor(LanReadColors.secondary)
                }
            }
        }
    }
    
    private func errorView(_ error: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 40))
                .foregroundColor(LanReadColors.warning)
            
            Text(NSLocalizedString("ai.summary.error.title", comment: "Error Generating Summary"))
                .font(.headline)
                .fontWeight(.medium)
            
            Text(error)
                .font(.body)
                .foregroundColor(LanReadColors.secondary)
                .multilineTextAlignment(.center)
            
            Button(action: refreshSummary) {
                HStack {
                    Image(systemName: "arrow.clockwise")
                    Text(NSLocalizedString("ai.summary.error.retry", comment: "Retry"))
                }
                .font(.headline)
                .foregroundColor(LanReadColors.paper)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(LanReadColors.accent)
                .cornerRadius(8)
            }
        }
        .padding()
    }
    
    private func checkAndGenerateSummary() {
        DebugLogger.info("AISummaryView: checkAndGenerateSummary 开始")
        
        // 刷新 Book 对象以确保获取最新数据
        viewContext.refresh(book, mergeChanges: true)
        
        requiresAccess = savedGuide == nil && book.fileFormat != PublishedReadingGuide.fileFormat &&
            !AIConsentManager.shared.hasExplicitPermission()
        if requiresAccess {
            showingSummary = true
        } else if savedGuide != nil {
            showingSummary = true
            Task {
                await summaryService.refreshSavedGuideIfNeeded(for: book)
            }
        } else {
            summaryService.error = nil
            summaryService.currentSummary = ""
            DebugLogger.info("AISummaryView: 书籍没有摘要，准备生成")
            generateSummaryWithStream()
        }
    }
    
    private func generateSummaryWithStream() {
        DebugLogger.info("AISummaryView: generateSummaryWithStream 开始")
        
        withAnimation(.easeInOut(duration: 0.3)) {
            DebugLogger.info("AISummaryView: 显示摘要容器")
            showingSummary = true
        }
        
        Task {
            do {
                DebugLogger.info("AISummaryView: 开始调用 summaryService.generateSummaryStream")
                for try await partialSummary in summaryService.generateSummaryStream(for: book) {
                    DebugLogger.info("AISummaryView: 收到部分摘要，长度 = \(partialSummary.count)")
                    // 流式输出已在service中处理
                }
                DebugLogger.success("AISummaryView: 摘要生成完成")
            } catch {
                requiresAccess = !AIConsentManager.shared.hasExplicitPermission()
                DebugLogger.error("AISummaryView: 生成摘要失败 - \(error.localizedDescription)")
                DebugLogger.error("AISummaryView: 错误详情 - \(error)")
            }
        }
    }
    
    private func refreshSummary() {
        summaryService.error = nil
        generateSummaryWithStream()
    }
    
    private func openSkimmingMode() {
        guard savedGuide != nil else {
            DebugLogger.info("AISummaryView: 摘要未完成，忽略进入Skimming Mode")
            return
        }
        DebugLogger.info("AISummaryView: 进入Skimming Mode - \(book.displayTitle)")
        if let onOpenSkimmingMode {
            onOpenSkimmingMode()
        } else {
            navigateToSkimmingMode = true
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = .autoupdatingCurrent
        return formatter.string(from: date)
    }
}

// 可展开的摘要卡片组件
struct AISummaryCard: View {
    let book: Book
    @State private var isExpanded = false
    
    var body: some View {
        VStack(spacing: 0) {
            // 卡片头部
            Button(action: {
                withAnimation(.easeInOut(duration: 0.3)) {
                    isExpanded.toggle()
                }
            }) {
                HStack {
                    Image(systemName: "brain.head.profile")
                        .foregroundColor(LanReadColors.accent)
                        .font(.title2)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(NSLocalizedString("ai.summary.title", comment: "AI Reading Guide"))
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(LanReadColors.ink)
                        
                        if book.aiSummary != nil {
                            Text(NSLocalizedString("ai.summary.card.view_detail", comment: "Tap to view details"))
                                .font(.caption)
                                .foregroundColor(LanReadColors.secondary)
                        } else {
                            Text(NSLocalizedString("ai.summary.card.generate", comment: "Tap to generate summary"))
                                .font(.caption)
                                .foregroundColor(LanReadColors.accent)
                        }
                    }
                    
                    Spacer()
                    
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(LanReadColors.secondary)
                        .font(.caption)
                }
                .padding()
                .background(LanReadColors.surface)
                .cornerRadius(12)
            }
            .buttonStyle(PlainButtonStyle())
            
            // 展开的摘要内容
            if isExpanded {
                AISummaryView(book: book)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

#Preview {
    let book = Book()
    book.title = "示例书籍"
    book.author = "示例作者"
    return AISummaryView(book: book)
        .padding()
}

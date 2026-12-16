//
//  AISummaryService.swift
//  LanRead
//
//  Created by AI Assistant on 2025/1/20.
//

import Foundation
import CoreData

struct BookSummary {
    let id: UUID
    let bookId: UUID
    let summary: String
    let keyPoints: [String]
    let chapterMappings: [ChapterMapping]
    let createdAt: Date
}

struct ChapterMapping {
    let chapterTitle: String
    let chapterOrder: Int
    let summary: String
    let keyPoints: [String]
}

class AISummaryService: ObservableObject {
    static let shared = AISummaryService()
    
    @Published var isGenerating = false
    @Published var generationProgress: Double = 0.0
    @Published var currentSummary: String = ""
    @Published var error: String?
    
    struct SavedGuideDetails: Codable {
        static let currentVersion = 1
        let sourceVersion: Int
        let keyPoints: [String]
        let language: String?

        init(keyPoints: [String], language: String? = nil) {
            self.sourceVersion = Self.currentVersion
            self.keyPoints = keyPoints
            self.language = language
        }
    }

    private let summaryLikeChapterContentLimit = 700
    private let sampledChapterContentLimit = 500
    @MainActor private var refreshingBooks: Set<NSManagedObjectID> = []
    
    private init() {}

    @MainActor
    func refreshSavedGuideIfNeeded(for book: Book) async {
        let language = AppSettings.shared.language.resolved()
        guard book.fileFormat != PublishedReadingGuide.fileFormat else { return }
        let bookID = book.objectID
        guard cachedSummary(for: book, language: language) == nil,
              let saved = cachedSummary(for: book, includingOutdated: true, language: language),
              AIConsentManager.shared.hasExplicitPermission(),
              let coordinator = book.managedObjectContext?.persistentStoreCoordinator,
              refreshingBooks.insert(bookID).inserted else { return }
        defer { refreshingBooks.remove(bookID) }

        do {
            let (text, points) = try await generateBookSummary(
                title: book.displayTitle, author: book.displayAuthor, metadata: book.metadata, language: language
            )
            guard !text.isEmpty else { throw AISummaryError.parseError }
            guard AppSettings.shared.language.resolved() == language else { return }
            // Save in a separate context so only a successful refresh reaches the reader.
            let context = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
            context.persistentStoreCoordinator = coordinator
            let languageCode = language.rawValue
            try await context.perform {
                guard let target = try context.existingObject(with: bookID) as? Book,
                      target.aiSummaryGeneratedAt == saved.createdAt else { return }
                let summary = BookSummary(id: UUID(), bookId: target.id, summary: text, keyPoints: points,
                                          chapterMappings: [], createdAt: Date())
                try Self.cacheSummary(summary, for: target, languageCode: languageCode)
            }
        } catch {
            DebugLogger.warning("AISummaryService: 更新已保存的导读失败 - \(error.localizedDescription)")
        }
    }
    
    func generateSummary(for book: Book) async throws -> BookSummary {
        let language = AppSettings.shared.language.resolved()
        await MainActor.run {
            isGenerating = true
            generationProgress = 0.0
            currentSummary = ""
            error = nil
        }
        
        defer {
            Task { @MainActor in
                isGenerating = false
                generationProgress = 0.0
            }
        }
        
        do {
            // 1. 检查是否已有缓存的摘要
            await updateProgress(0.1)
            if let cachedSummary = cachedSummary(for: book, language: language) {
                await MainActor.run {
                    currentSummary = cachedSummary.summary
                }
                return cachedSummary
            }
            
            guard book.fileFormat != PublishedReadingGuide.fileFormat else { throw AISummaryError.invalidBookContent }
            // 解析书籍内容并生成全书摘要
            await updateProgress(0.45)
            let bookSummary = try await generateBookSummary(
                title: book.displayTitle, author: book.displayAuthor, metadata: book.metadata, language: language
            )
            
            // 4. 创建完整摘要对象（略读/章节摘要改为按需生成，不在此阶段调用）
            await updateProgress(0.7)
            let summary = BookSummary(
                id: UUID(),
                bookId: book.id,
                summary: bookSummary.summary,
                keyPoints: bookSummary.keyPoints,
                chapterMappings: [],
                createdAt: Date()
            )
            
            // 5. 缓存摘要
            await updateProgress(0.9)
            try Self.cacheSummary(summary, for: book, languageCode: language.rawValue)
            
            await updateProgress(1.0)
            await MainActor.run {
                currentSummary = summary.summary
            }
            
            return summary
            
        } catch {
            await MainActor.run {
                self.error = error.localizedDescription
            }
            if let previous = cachedSummary(for: book, includingOutdated: true, language: language) {
                await MainActor.run { currentSummary = previous.summary }
                return previous
            }
            throw error
        }
    }
    
    func generateSummaryStream(for book: Book) -> AsyncThrowingStream<String, Error> {
        let language = AppSettings.shared.language.resolved()
        DebugLogger.info("AISummaryService: generateSummaryStream 调用")
        DebugLogger.info("AISummaryService: 书籍 = \(book.displayTitle)")
        
        return AsyncThrowingStream { continuation in
            Task {
                do {
                    DebugLogger.info("AISummaryService: 开始流式生成流程")
                    
                    await MainActor.run {
                        isGenerating = true
                        generationProgress = 0.0
                        currentSummary = ""
                        error = nil
                        DebugLogger.info("AISummaryService: 状态已重置")
                    }
                    
                    // 检查缓存
                    DebugLogger.info("AISummaryService: 检查是否有缓存的摘要")
                    if let cachedSummary = cachedSummary(for: book, language: language) {
                        DebugLogger.success("AISummaryService: 找到缓存的摘要，使用缓存")
                        // 模拟流式输出缓存的摘要
                        await simulateStreamOutput(cachedSummary.summary, continuation: continuation)
                        continuation.finish()
                        
                        await MainActor.run {
                            isGenerating = false
                        }
                        return
                    }
                    
                    guard book.fileFormat != PublishedReadingGuide.fileFormat else { throw AISummaryError.invalidBookContent }
                    DebugLogger.info("AISummaryService: 没有缓存，需要生成新摘要")
                    
                    // 解析书籍内容
                    DebugLogger.info("AISummaryService: 开始解析书籍内容")
                    let chapters = try parseBookContent(book.metadata)
                    DebugLogger.success("AISummaryService: 书籍内容解析完成，共 \(chapters.count) 个章节")
                    
                    // 生成摘要并流式输出
                    try await generateSummaryWithStream(book: book, chapters: chapters, language: language, continuation: continuation)
                    
                    continuation.finish()
                    
                    await MainActor.run {
                        isGenerating = false
                        DebugLogger.success("AISummaryService: 流式生成完成，状态已更新")
                    }
                    
                } catch {
                    DebugLogger.error("AISummaryService: 流式生成出错 - \(error.localizedDescription)")
                    DebugLogger.error("AISummaryService: 错误详情 - \(error)")
                    
                    await MainActor.run {
                        self.error = error.localizedDescription
                        currentSummary = cachedSummary(for: book, includingOutdated: true, language: language)?.summary ?? ""
                        isGenerating = false
                    }
                    continuation.finish(throwing: error)
                }
            }
        }
    }
    
    private func parseBookContent(_ metadata: String?) throws -> [Chapter] {
        DebugLogger.info("AISummaryService: 开始解析书籍内容")
        
        guard let metadataString = metadata,
              let metadataData = metadataString.data(using: .utf8) else {
            DebugLogger.error("AISummaryService: 书籍metadata无效或为空")
            throw AISummaryError.invalidBookContent
        }
        
        DebugLogger.info("AISummaryService: metadata长度 = \(metadataString.count) 字符")
        
        let chaptersData = try JSONDecoder().decode([[String: String]].self, from: metadataData)
        DebugLogger.info("AISummaryService: 成功解码章节数据，原始章节数 = \(chaptersData.count)")
        
        let chapters = chaptersData.compactMap { chapterDict -> Chapter? in
            guard let title = chapterDict["title"],
                  let content = chapterDict["content"],
                  let orderString = chapterDict["order"],
                  let order = Int(orderString) else {
                DebugLogger.warning("AISummaryService: 跳过无效章节数据")
                return nil
            }
            return Chapter(title: title, content: content, htmlContent: "", order: order)
        }
        
        DebugLogger.success("AISummaryService: 书籍内容解析完成，有效章节数 = \(chapters.count)")
        
        // 输出前几个章节的信息
        for (index, chapter) in chapters.prefix(3).enumerated() {
            DebugLogger.info("AISummaryService: 章节[\(index+1)] - 标题=\(chapter.title), 内容长度=\(chapter.content.count)字符")
        }
        
        return chapters
    }
    
    private func generateBookSummary(title: String, author: String, metadata: String?, language: AppLanguage) async throws -> (summary: String, keyPoints: [String]) {
        let chapters = try parseBookContent(metadata)
        DebugLogger.info("AISummaryService: 开始生成书籍摘要")
        DebugLogger.info("AISummaryService: 书籍 = \(title)")
        DebugLogger.info("AISummaryService: 章节数 = \(chapters.count)")
        
        let response = try await generateBookSummaryRawResponse(title: title, author: author, chapters: chapters, language: language)
        DebugLogger.success("AISummaryService: AI API调用成功")
        
        // 解析响应
        let result = parseSummaryResponse(response)
        DebugLogger.info("AISummaryService: 摘要长度 = \(result.summary.count)")
        DebugLogger.info("AISummaryService: 关键要点数 = \(result.keyPoints.count)")
        
        return result
    }
    
    private func generateChapterSummaries(chapters: [Chapter]) async throws -> [ChapterMapping] {
        DebugLogger.info("AISummaryService: 开始生成章节摘要")
        DebugLogger.info("AISummaryService: 总章节数 = \(chapters.count)")
        
        var mappings: [ChapterMapping] = []
        
        for (index, chapter) in chapters.enumerated() {
            DebugLogger.info("AISummaryService: 处理章节 [\(index+1)/\(chapters.count)] - \(chapter.title)")
            
            let prompt = buildChapterSummaryPrompt(chapter: chapter)
            let response = try await callAIAPI(prompt: prompt, source: .chapterSummary)
            let (summary, keyPoints) = parseSummaryResponse(response)
            
            let mapping = ChapterMapping(
                chapterTitle: chapter.title,
                chapterOrder: chapter.order,
                summary: summary,
                keyPoints: keyPoints
            )
            mappings.append(mapping)
            
            DebugLogger.success("AISummaryService: 章节[\(index+1)]摘要生成完成")
        }
        
        DebugLogger.success("AISummaryService: 所有章节摘要生成完成，共\(mappings.count)个")
        
        return mappings
    }
    
    @MainActor
    private func generateSummaryWithStream(book: Book, chapters: [Chapter], language: AppLanguage, continuation: AsyncThrowingStream<String, Error>.Continuation) async throws {
        DebugLogger.info("AISummaryService: 开始流式生成摘要")
        DebugLogger.info("AISummaryService: 书籍 = \(book.displayTitle)")
        
        let fullSummary = try await generateBookSummaryRawResponse(title: book.displayTitle, author: book.displayAuthor, chapters: chapters, language: language)
        DebugLogger.success("AISummaryService: 流式API调用完成")
        DebugLogger.info("AISummaryService: 完整摘要长度 = \(fullSummary.count)")
        
        await simulateStreamOutput(fullSummary, continuation: continuation)
        DebugLogger.success("AISummaryService: 流式输出完成")
        
        // 解析与缓存生成的摘要（章节级摘要改为按需生成）
        let (summary, keyPoints) = parseSummaryResponse(fullSummary)
        let bookSummary = BookSummary(
            id: UUID(),
            bookId: book.id,
            summary: summary,
            keyPoints: keyPoints,
            chapterMappings: [],
            createdAt: Date()
        )
        try Self.cacheSummary(bookSummary, for: book, languageCode: language.rawValue)
        currentSummary = summary
        generationProgress = 1.0
        DebugLogger.success("AISummaryService: 摘要已缓存到Core Data")
    }
    
    private func simulateStreamOutput(_ text: String, continuation: AsyncThrowingStream<String, Error>.Continuation) async {
        DebugLogger.info("AISummaryService: 开始模拟流式输出")
        DebugLogger.info("AISummaryService: 文本总长度 = \(text.count) 字符")
        
        let words = text.components(separatedBy: " ")
        DebugLogger.info("AISummaryService: 分词数量 = \(words.count)")
        
        var currentText = ""
        
        for (index, word) in words.enumerated() {
            currentText += word + " "
            let textSnapshot = currentText
            continuation.yield(textSnapshot)
            
            await MainActor.run {
                currentSummary = textSnapshot
                generationProgress = Double(index + 1) / Double(words.count)
            }
            
            // 每10个词输出一次进度日志
            if (index + 1) % 10 == 0 {
                DebugLogger.info("AISummaryService: 流式输出进度 = \(Int(Double(index + 1) / Double(words.count) * 100))%")
            }
            
            // 模拟网络延迟
            try? await Task.sleep(nanoseconds: 50_000_000) // 50ms
        }
        
        DebugLogger.success("AISummaryService: 流式输出完成")
    }
    
    private func generateBookSummaryRawResponse(title: String, author: String, chapters: [Chapter], language: AppLanguage) async throws -> String {
        guard AIConsentManager.shared.hasExplicitPermission() else { throw AISummaryError.permissionRequired }
        let prompt = try bookSummaryPrompt(title: title, author: author, chapters: chapters, language: language)
        return try await callAIAPI(prompt: prompt, source: .startReading, temperature: 0.3)
    }

    func bookSummaryPrompt(
        for book: Book,
        chapters: [Chapter],
        language outputLanguage: AppLanguage = AppSettings.shared.language.resolved()
    ) throws -> String {
        try bookSummaryPrompt(title: book.displayTitle, author: book.displayAuthor, chapters: chapters, language: outputLanguage)
    }

    private func bookSummaryPrompt(title: String, author: String, chapters: [Chapter], language outputLanguage: AppLanguage) throws -> String {
        let ordered = chapters.sorted { $0.order < $1.order }
        let summaryChapters = findSummaryLikeChapters(in: ordered)
        var excerpts = buildChapterContentBlock(
            chapters: Array(summaryChapters.prefix(6)), maxCharactersPerChapter: summaryLikeChapterContentLimit
        )
        if excerpts.isEmpty {
            excerpts = buildChapterContentBlock(
                chapters: pickSampledChapters(from: ordered), maxCharactersPerChapter: sampledChapterContentLimit
            )
        }
        if excerpts.isEmpty {
            // Front matter, cover pages and diagrams can be text-free.
            for chapter in ordered {
                excerpts = buildChapterContentBlock(chapters: [chapter], maxCharactersPerChapter: sampledChapterContentLimit)
                if !excerpts.isEmpty { break }
            }
        }
        guard !excerpts.isEmpty else { throw AISummaryError.invalidBookContent }
        DebugLogger.info("AISummaryService: 开始构建摘要提示词")
        DebugLogger.info("AISummaryService: 当前应用语言设置 = \(outputLanguage.rawValue)")
        
        // Get localized strings based on user's language setting
        let bookName = LocalizationHelper.localizedString("ai.summary.book_name", language: outputLanguage)
        let authorLabel = LocalizationHelper.localizedString("ai.summary.author", language: outputLanguage)
        let chapterCount = LocalizationHelper.localizedString("ai.summary.chapter_count", language: outputLanguage)
        
        let bookInfo = """
        \(bookName) \(normalizeTitle(title))
        \(authorLabel) \(normalizeTitle(author))
        \(chapterCount) \(chapters.count)
        """
        
        // Get localized prompt strings
        let promptTitle = LocalizationHelper.localizedString("ai.summary.book.prompt.title", language: outputLanguage)
        let bookInfoLabel = LocalizationHelper.localizedString("ai.summary.book.prompt.book_info", language: outputLanguage)
        let contentExcerpt = LocalizationHelper.localizedString("ai.summary.book.prompt.content_excerpt", language: outputLanguage)
        let requirements = LocalizationHelper.localizedString("ai.summary.book.prompt.requirements", language: outputLanguage)
        let requirement1 = LocalizationHelper.localizedString("ai.summary.book.prompt.requirement1", language: outputLanguage)
        let requirement2 = LocalizationHelper.localizedString("ai.summary.book.prompt.requirement2", language: outputLanguage)
        let requirement3 = LocalizationHelper.localizedString("ai.summary.book.prompt.requirement3", language: outputLanguage)
        let format = LocalizationHelper.localizedString("ai.summary.book.prompt.format", language: outputLanguage)
        let format1 = LocalizationHelper.localizedString("ai.summary.book.prompt.format1", language: outputLanguage)
        let format2 = LocalizationHelper.localizedString("ai.summary.book.prompt.format2", language: outputLanguage)
        let language = LocalizationHelper.localizedString("ai.summary.book.prompt.language", language: outputLanguage)
        
        var promptSections: [String] = [
            promptTitle,
            "\(bookInfoLabel)\n\(bookInfo)",
            LocalizationHelper.localizedString("ai.summary.book.prompt.source_policy", language: outputLanguage)
        ]
        
        promptSections.append("Table of Contents:\n\(buildTableOfContents(from: ordered))")
        promptSections.append("\(contentExcerpt)\n\(excerpts)")

        promptSections.append(
            """
            \(requirements)
            \(requirement1)
            \(requirement2)
            \(requirement3)
            
            \(format)
            \(format1)
            \(format2)
            \(language)
            """
        )
        
        let prompt = promptSections.joined(separator: "\n\n")
        
        DebugLogger.info("AISummaryService: 提示词总长度 = \(prompt.count) 字符")
        
        return prompt
    }
    
    private func buildTableOfContents(from chapters: [Chapter]) -> String {
        chapters.enumerated().map { index, chapter in
            "\(index + 1). \(normalizeTitle(chapter.title))"
        }.joined(separator: "\n")
    }
    
    private func buildChapterContentBlock(chapters: [Chapter], maxCharactersPerChapter: Int) -> String {
        chapters.compactMap { chapter -> String? in
            let title = normalizeTitle(chapter.title)
            let cleaned = cleanAndCompressText(chapter.content)
            guard !cleaned.isEmpty else { return nil }
            let excerpt = String(cleaned.prefix(maxCharactersPerChapter))
            let suffix = cleaned.count > maxCharactersPerChapter ? "..." : ""
            return "【\(title)】\n\(excerpt)\(suffix)"
        }.joined(separator: "\n\n")
    }
    
    private func pickSampledChapters(from chapters: [Chapter]) -> [Chapter] {
        let count = chapters.count
        guard count > 0 else { return [] }
        
        if count <= 6 {
            return chapters
        }
        
        var selectedIndices = Set<Int>()
        
        selectedIndices.insert(0)
        selectedIndices.insert(1)
        
        let middleLeft = max(0, (count / 2) - 1)
        let middleRight = min(count - 1, middleLeft + 1)
        selectedIndices.insert(middleLeft)
        selectedIndices.insert(middleRight)
        
        selectedIndices.insert(max(0, count - 2))
        selectedIndices.insert(max(0, count - 1))
        
        return selectedIndices
            .sorted()
            .map { chapters[$0] }
    }
    
    private func findSummaryLikeChapters(in chapters: [Chapter]) -> [Chapter] {
        chapters.filter { chapter in
            let title = normalizeTitle(chapter.title).lowercased()
            return summaryLikeKeywords.contains { keyword in
                title.contains(keyword)
            }
        }
    }
    
    private var summaryLikeKeywords: [String] {
        [
            "前言", "序言", "序章", "导言", "引言", "内容提要", "提要", "摘要", "概述", "总论", "总览", "结语", "结论", "后记", "跋", "尾声", "附录",
            "preface", "foreword", "prologue", "introduction", "abstract", "overview", "summary", "synopsis", "conclusion", "afterword", "epilogue",
            "acknowledg", "about this book", "final thoughts", "closing remarks",
            "まえがき", "はじめに", "序文", "序章", "導入", "要約", "概要", "結論", "終章", "あとがき", "エピローグ",
            "서문", "머리말", "프롤로그", "도입", "요약", "개요", "결론", "맺음말", "후기", "에필로그"
        ]
    }
    
    private func normalizeTitle(_ text: String) -> String {
        text
            .replacingOccurrences(of: "\r\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\u{00A0}", with: " ")
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private func cleanAndCompressText(_ text: String) -> String {
        var normalized = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .replacingOccurrences(of: "\u{00A0}", with: " ")
            .replacingOccurrences(of: "\u{200B}", with: "")
        
        normalized = normalized.replacingOccurrences(of: #"[ \t]+"#, with: " ", options: .regularExpression)
        
        let rawLines = normalized.components(separatedBy: .newlines)
        var cleanedLines: [String] = []
        var previousWasEmpty = false
        
        for rawLine in rawLines {
            var line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            
            if line.isEmpty {
                if !previousWasEmpty {
                    cleanedLines.append("")
                    previousWasEmpty = true
                }
                continue
            }
            
            if shouldDropNoiseLine(line) {
                continue
            }
            
            line = line.replacingOccurrences(of: #"[-=*~_•·]{6,}"#, with: " ", options: .regularExpression)
            line = line.replacingOccurrences(of: #"[ \t]{2,}"#, with: " ", options: .regularExpression)
            line = line.trimmingCharacters(in: .whitespacesAndNewlines)
            
            guard !line.isEmpty else {
                continue
            }
            
            cleanedLines.append(line)
            previousWasEmpty = false
        }
        
        return cleanedLines
            .joined(separator: "\n")
            .replacingOccurrences(of: #"\n{3,}"#, with: "\n\n", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private func shouldDropNoiseLine(_ line: String) -> Bool {
        if line.range(of: #"^[-=*~_•·]{4,}$"#, options: .regularExpression) != nil {
            return true
        }
        
        if line.range(of: #"^\d{1,4}$"#, options: .regularExpression) != nil {
            return true
        }
        
        if line.range(of: #"^(?i:page)\s*\d+(\s*/\s*\d+)?$"#, options: .regularExpression) != nil {
            return true
        }
        
        if line.range(of: #"^(?i:p\.)\s*\d+$"#, options: .regularExpression) != nil {
            return true
        }
        
        if line.range(of: #"^第\s*\d+\s*页$"#, options: .regularExpression) != nil {
            return true
        }
        
        return false
    }
    
    private func buildChapterSummaryPrompt(chapter: Chapter) -> String {
        DebugLogger.info("AISummaryService: 开始构建章节摘要提示词")
        DebugLogger.info("AISummaryService: 章节标题 = \(chapter.title)")
        DebugLogger.info("AISummaryService: 当前应用语言设置 = \(AppSettings.shared.language.rawValue)")
        
        // Get localized strings based on user's language setting
        let promptTitle = LocalizationHelper.localizedString("ai.summary.chapter.prompt.title", comment: "")
        let chapterTitle = LocalizationHelper.localizedString("ai.summary.chapter.prompt.chapter_title", comment: "")
        let chapterContent = LocalizationHelper.localizedString("ai.summary.chapter.prompt.chapter_content", comment: "")
        let requirements = LocalizationHelper.localizedString("ai.summary.chapter.prompt.requirements", comment: "")
        let requirement1 = LocalizationHelper.localizedString("ai.summary.chapter.prompt.requirement1", comment: "")
        let requirement2 = LocalizationHelper.localizedString("ai.summary.chapter.prompt.requirement2", comment: "")
        let format = LocalizationHelper.localizedString("ai.summary.chapter.prompt.format", comment: "")
        let language = LocalizationHelper.localizedString("ai.summary.chapter.prompt.language", comment: "")
        
        // Include full chapter content or more substantial portion for accurate summary
        // Use up to 5000 characters or full content if shorter
        let maxContentLength = 5000
        let cleanedContent = cleanAndCompressText(chapter.content)
        let contentToUse = cleanedContent.count > maxContentLength ?
            String(cleanedContent.prefix(maxContentLength)) + "..." :
            cleanedContent
        
        let prompt = """
        \(promptTitle)
        
        \(chapterTitle) \(chapter.title)
        \(chapterContent) \(contentToUse)
        
        \(requirements)
        \(requirement1)
        \(requirement2)
        
        \(format)
        \(language)
        """
        
        DebugLogger.info("AISummaryService: === 章节提示词开始 ===")
        DebugLogger.info("\n\(prompt)")
        DebugLogger.info("AISummaryService: === 章节提示词结束 ===")
        
        return prompt
    }
    
    private func callAIAPI(
        prompt: String,
        source: UsageMetricsSource,
        temperature: Double = 0.7,
        maxTokens: Int = 2000
    ) async throws -> String {
        guard AIConsentManager.shared.hasExplicitPermission() else {
            DebugLogger.warning("AISummaryService: 用户未授权，已阻止 AI 请求")
            throw AISummaryError.permissionRequired
        }

        let config = try await AIConfig.current()
        
        DebugLogger.info("AISummaryService: ===== 开始调用AI API =====")
        DebugLogger.info("AISummaryService: API端点 = \(config.endpoint)")
        DebugLogger.info("AISummaryService: 模型 = \(config.model)")
        DebugLogger.info("AISummaryService: API Key 已加载")
        DebugLogger.info("AISummaryService: 提示词长度 = \(prompt.count) 字符")
        
        // Construct the API request URL
        guard let url = URL(string: "\(config.endpoint)/chat/completions") else {
            DebugLogger.error("AISummaryService: 无效的API端点URL")
            throw AISummaryError.apiError("Invalid API endpoint URL")
        }
        
        // Prepare the request body
        var requestBody: [String: Any] = [
            "model": config.model,
            "messages": [
                ["role": "user", "content": prompt]
            ],
            "temperature": temperature,
            "max_tokens": maxTokens
        ]
        if AICompatibilityOptions.shouldExplicitlyDisableThinking(for: config.endpoint) {
            requestBody["enable_thinking"] = false
        }
        
        DebugLogger.info("AISummaryService: 准备API请求体")
        
        guard let jsonData = try? JSONSerialization.data(withJSONObject: requestBody) else {
            DebugLogger.error("AISummaryService: 请求体序列化失败")
            throw AISummaryError.apiError("Failed to serialize request body")
        }
        
        // Create the URL request
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = jsonData
        request.timeoutInterval = 60.0

        let startTime = Date()
        let requestBytes = jsonData.count
        var statusCode = 0
        var tokensUsed: Int?
        var errorReason: String?
        defer {
            let latency = Date().timeIntervalSince(startTime) * 1000
            UsageMetricsReporter.shared.record(
                interface: UsageMetricsInterface.chatCompletions,
                statusCode: statusCode,
                latencyMs: latency,
                requestBytes: requestBytes,
                tokens: tokensUsed,
                retryCount: 0,
                source: source,
                errorReason: errorReason
            )
        }
        
        DebugLogger.info("AISummaryService: 发送API请求...")
        
        // Make the API call
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                DebugLogger.error("AISummaryService: 响应类型无效")
                throw AISummaryError.networkError
            }
            
            DebugLogger.info("AISummaryService: HTTP状态码 = \(httpResponse.statusCode)")
            statusCode = httpResponse.statusCode
            
            guard httpResponse.statusCode == 200 else {
                let errorMessage = String(data: data, encoding: .utf8) ?? "Unknown error"
                DebugLogger.error("AISummaryService: API返回错误 - \(errorMessage)")
                errorReason = errorMessage
                throw AISummaryError.apiError("API returned status code \(httpResponse.statusCode): \(errorMessage)")
            }
            
            // Parse the response
            guard let completion = AIChatCompletion(data: data) else {
                DebugLogger.error("AISummaryService: 响应解析失败")
                let responseString = String(data: data, encoding: .utf8) ?? "Unable to decode"
                DebugLogger.error("AISummaryService: 原始响应 = \(responseString)")
                throw AISummaryError.parseError
            }
            
            tokensUsed = completion.tokens
            let content = completion.content
            
            DebugLogger.success("AISummaryService: API请求成功")
            DebugLogger.info("AISummaryService: === AI响应 (Response) 开始 ===")
            DebugLogger.info("\n\(content)")
            DebugLogger.info("AISummaryService: === AI响应 (Response) 结束 ===")
            DebugLogger.info("AISummaryService: 响应内容长度 = \(content.count) 字符")
            DebugLogger.success("AISummaryService: ===== AI API调用完成 =====")
            
            return content
            
        } catch let error as AIConfigError {
            DebugLogger.error("AISummaryService: 配置错误 - \(error.localizedDescription)")
            errorReason = error.localizedDescription
            throw AISummaryError.apiError(error.localizedDescription)
        } catch let error as AISummaryError {
            errorReason = error.localizedDescription
            throw error
        } catch {
            DebugLogger.error("AISummaryService: 网络请求失败 - \(error.localizedDescription)")
            errorReason = error.localizedDescription
            throw AISummaryError.networkError
        }
    }
    
    private func generateLocalizedMockResponse() -> String {
        switch AppSettings.shared.language.resolved() {
        case .zhHans:
            return """
            # 书籍总结
            
            这是一本关于**个人成长**和*自我发现*的精彩作品。作者通过生动的故事情节，展现了主人公在人生旅途中的种种经历和感悟。书中深入探讨了人性的复杂性、成长的必要性以及面对挑战时的勇气与智慧。
            
            ## 主要内容
            
            通过阅读这本书，读者可以获得关于人生意义、价值观塑造以及如何在困境中保持希望的深刻启发。作者的文笔优美，情节引人入胜，既有**哲理思考**又有*情感共鸣*，是一本值得反复品读的佳作。
            
            ### 核心要点
            
            - 探索个人成长的心路历程
            - 面对人生挑战的智慧与勇气
            - 价值观的形成与人生意义的思考
            - 在困境中保持希望与坚持的重要性
            - 人际关系与自我认知的平衡
            
            ### 推荐理由
            
            1. **深刻的哲理思考** - 引发读者对人生的深度思考
            2. **生动的故事情节** - 通过故事传达深刻道理
            3. **实用的人生智慧** - 提供面对挑战的实用建议
            """
            
        case .ja:
            return """
            これは個人の成長と自己発見に関する素晴らしい作品です。著者は生き生きとした物語を通じて、主人公の人生における様々な経験と気づきを描いています。本書は人間性の複雑さ、成長の必要性、そして困難に直面する際の勇気と知恵を深く探求しています。
            
            本書を読むことで、読者は人生の意味、価値観の形成、そして困難な状況で希望を持ち続ける方法について深い洞察を得ることができます。著者の文章は美しく、物語は魅力的で、哲学的思考と感情的共鳴の両方を備えた、何度も読み返す価値のある名作です。
            
            • 個人の成長の道のりを探求
            • 人生の課題に対する知恵と勇気
            • 価値観の形成と人生の意味の考察
            • 困難な状況で希望と忍耐を保つ重要性
            • 人間関係と自己認識のバランス
            """
            
        case .ko:
            return """
            이것은 개인의 성장과 자기 발견에 관한 훌륭한 작품입니다. 저자는 생생한 스토리를 통해 주인공이 인생 여정에서 겪는 다양한 경험과 깨달음을 보여줍니다. 책은 인간성의 복잡성, 성장의 필요성, 그리고 도전에 직면했을 때의 용기와 지혜를 깊이 탐구합니다.
            
            이 책을 읽으면서 독자는 인생의 의미, 가치관 형성, 그리고 역경 속에서 희망을 유지하는 방법에 대한 깊은 통찰을 얻을 수 있습니다. 저자의 문체는 아름답고 줄거리는 매력적이며, 철학적 사고와 감정적 공명을 모두 갖춘 반복해서 읽을 가치가 있는 걸작입니다.
            
            • 개인 성장의 여정 탐구
            • 인생의 도전에 대한 지혜와 용기
            • 가치관 형성과 인생의 의미에 대한 고찰
            • 역경 속에서 희망과 인내를 유지하는 중요성
            • 인간관계와 자기 인식의 균형
            """
            
        case .hi:
            return """
            # पुस्तक का सारांश

            यह पुस्तक व्यक्तिगत विकास और खुद को समझने की यात्रा पर आधारित है। लेखक मुख्य पात्र के अनुभवों से दिखाते हैं कि मुश्किल समय में साहस और उम्मीद कैसे बनाए रखें।

            ## मुख्य बिंदु

            - अपने अनुभवों से सीखना और आगे बढ़ना
            - कठिन फ़ैसलों में अपने मूल्यों को पहचानना
            - रिश्तों और आत्म-चिंतन के बीच संतुलन बनाना
            """
        case .system, .en:
            return """
            This is an excellent work about personal growth and self-discovery. Through vivid storytelling, the author presents the protagonist's various experiences and insights throughout their life journey. The book deeply explores the complexity of human nature, the necessity of growth, and the courage and wisdom needed when facing challenges.
            
            By reading this book, readers can gain profound insights into the meaning of life, the formation of values, and how to maintain hope in difficult circumstances. The author's writing is beautiful, the plot is engaging, and it offers both philosophical reflection and emotional resonance, making it a masterpiece worth reading repeatedly.
            
            • Exploring the journey of personal growth
            • Wisdom and courage in facing life's challenges
            • Formation of values and reflection on life's meaning
            • The importance of maintaining hope and perseverance in adversity
            • Balance between interpersonal relationships and self-awareness
            """
        }
    }
    
    func parseSummaryResponse(_ response: String) -> (summary: String, keyPoints: [String]) {
        DebugLogger.info("AISummaryService: 开始解析AI响应")
        DebugLogger.info("AISummaryService: 响应总长度 = \(response.count) 字符")
        
        let lines = response.components(separatedBy: "\n")
        DebugLogger.info("AISummaryService: 响应总行数 = \(lines.count)")
        
        var summaryLines: [String] = []
        var keyPoints: [String] = []
        var isKeyPointsSection = false
        
        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
            
            if trimmedLine.hasPrefix("•") {
                isKeyPointsSection = true
                let keyPoint = trimmedLine.replacingOccurrences(of: "• ", with: "")
                keyPoints.append(keyPoint)
                DebugLogger.info("AISummaryService: 解析到关键要点 [\(keyPoints.count)]: \(keyPoint)")
            } else if !isKeyPointsSection {
                summaryLines.append(trimmedLine)
            }
        }
        
        let finalSummary = summaryLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        
        DebugLogger.success("AISummaryService: 响应解析完成")
        DebugLogger.info("AISummaryService: 摘要长度 = \(finalSummary.count) 字符")
        DebugLogger.info("AISummaryService: 关键要点数量 = \(keyPoints.count)")
        
        return (summary: finalSummary, keyPoints: keyPoints)
    }
    
    func cachedSummary(
        for book: Book,
        includingOutdated: Bool = false,
        language: AppLanguage = AppSettings.shared.language.resolved()
    ) -> BookSummary? {
        guard let text = book.aiSummary, !text.isEmpty, let date = book.aiSummaryGeneratedAt else { return nil }
        let data = Data((book.aiKeyPoints ?? "").utf8)
        let decoder = JSONDecoder()
        let details = try? decoder.decode(SavedGuideDetails.self, from: data)
        if book.fileFormat == PublishedReadingGuide.fileFormat {
            let points = (try? decoder.decode([String].self, from: data)) ?? []
            return BookSummary(id: book.id, bookId: book.id, summary: text, keyPoints: points, chapterMappings: [], createdAt: date)
        }
        if let cachedLanguage = details?.language {
            guard cachedLanguage == language.rawValue else { return nil }
        } else if language == .hi {
            // A guide saved before language tracking cannot be reused as Hindi.
            return nil
        }
        let freshSince = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        guard includingOutdated || (details?.sourceVersion == SavedGuideDetails.currentVersion && date >= freshSince) else { return nil }
        let points = details?.keyPoints ?? (try? decoder.decode([String].self, from: data)) ?? []
        return BookSummary(id: book.id, bookId: book.id, summary: text, keyPoints: points,
                           chapterMappings: [], createdAt: date)
    }

    private static func cacheSummary(_ summary: BookSummary, for book: Book, languageCode: String) throws {
        DebugLogger.info("AISummaryService: 开始缓存摘要")
        DebugLogger.info("AISummaryService: 书籍 = \(book.displayTitle)")
        DebugLogger.info("AISummaryService: 摘要长度 = \(summary.summary.count)")
        DebugLogger.info("AISummaryService: 关键要点数 = \(summary.keyPoints.count)")
        
        let keyPointsData = try JSONEncoder().encode(SavedGuideDetails(keyPoints: summary.keyPoints, language: languageCode))
        let keyPointsString = String(data: keyPointsData, encoding: .utf8)
        
        DebugLogger.info("AISummaryService: 关键要点已序列化为JSON")
        
        book.aiSummary = summary.summary
        book.aiKeyPoints = keyPointsString
        book.aiSummaryGeneratedAt = summary.createdAt
        book.updatedAt = Date()
        
        DebugLogger.info("AISummaryService: Book对象属性已更新")
        
        // 保存到Core Data
        guard let context = book.managedObjectContext else {
            DebugLogger.warning("AISummaryService: Book对象没有关联的managedObjectContext")
            throw AISummaryError.apiError("Book对象没有关联的管理对象上下文")
        }
        
        DebugLogger.info("AISummaryService: 准备保存到Core Data")
        DebugLogger.info("AISummaryService: Context has changes: \(context.hasChanges)")
        
        do {
            try context.save()
            DebugLogger.success("AISummaryService: 摘要已成功保存到Core Data")
            
            // 验证保存是否成功
            DebugLogger.info("AISummaryService: 验证保存结果...")
            DebugLogger.info("AISummaryService: book.aiSummary 长度 = \(book.aiSummary?.count ?? 0)")
            DebugLogger.info("AISummaryService: book.aiSummaryGeneratedAt = \(String(describing: book.aiSummaryGeneratedAt))")
        } catch {
            DebugLogger.error("AISummaryService: Core Data 保存失败 - \(error.localizedDescription)")
            throw error
        }
    }
    
    @MainActor
    private func updateProgress(_ progress: Double) {
        generationProgress = progress
    }
}

enum AISummaryError: LocalizedError {
    case invalidBookContent
    case apiError(String)
    case networkError
    case parseError
    case permissionRequired
    
    var errorDescription: String? {
        switch self {
        case .invalidBookContent:
            return LocalizationHelper.localizedString("ai.error.invalid_book")
        case .apiError(let message):
            return message
        case .networkError:
            return LocalizationHelper.localizedString("ai.error.network")
        case .parseError:
            return LocalizationHelper.localizedString("ai.error.parse")
        case .permissionRequired:
            return LocalizationHelper.localizedString("ai.error.permission_required", comment: "")
        }
    }
}

import Foundation
import Testing
@testable import LanRead

struct AIReadingWorkflowTests {
    @Test(arguments: ["", " \n\t ", "\u{3000}"])
    func blankProviderMessagesCannotBecomeReadingResults(_ message: String) throws {
        let data = try JSONSerialization.data(withJSONObject: ["choices": [["message": ["content": message]]]])
        #expect(AIChatCompletion(data: data) == nil)
    }

    @Test
    func preservesMarkdownAndAcceptsProviderTokenFormats() throws {
        let content = "# Guide\n\n• A rotating lens"
        for usage in [["total_tokens": 12, "completion_tokens": 5], ["completion_tokens": 12]] {
            let data = try JSONSerialization.data(withJSONObject: [
                "choices": [["message": ["content": content]]], "usage": usage
            ])
            let result = try #require(AIChatCompletion(data: data))
            #expect(result.content == content)
            #expect(result.tokens == 12)
        }
    }

    @Test
    func summaryErrorsReachTheReaderWithTheirExplanation() {
        let denied: Error = AISummaryError.permissionRequired
        let offline: Error = AISummaryError.networkError
        let malformed: Error = AISummaryError.parseError
        let service: Error = AISummaryError.apiError("Service temporarily unavailable")
        #expect(denied.localizedDescription == LocalizationHelper.localizedString("ai.error.permission_required"))
        #expect(offline.localizedDescription == LocalizationHelper.localizedString("ai.error.network"))
        #expect(malformed.localizedDescription == LocalizationHelper.localizedString("ai.error.parse"))
        #expect(service.localizedDescription == "Service temporarily unavailable")
    }

    @Test
    func usesNewProviderConfigurationWhenThePreviousOneExpires() async {
        let cache = SecureAIConfigCache()
        let first = SecureAIConfiguration(apiKey: "test", endpoint: "https://example.invalid", model: "first")
        let next = SecureAIConfiguration(apiKey: "test", endpoint: "https://example.invalid", model: "next")
        let issuedAt = Date(timeIntervalSince1970: 100)
        let expiry = issuedAt.addingTimeInterval(30)
        await cache.store(first, for: "session", issuedAt: issuedAt, expiresIn: 30)
        #expect(await cache.cached(for: "session", at: issuedAt)?.model == "first")
        #expect(await cache.cached(for: "session", at: expiry) == nil)
        await cache.store(next, for: "session", issuedAt: expiry, expiresIn: 30)
        await cache.store(first, for: "session", issuedAt: issuedAt, expiresIn: 30)
        #expect(await cache.cached(for: "session", at: expiry)?.model == "next")
    }

    @Test @MainActor
    func guidePromptRequiresEvidenceEvenForAFamiliarTitle() throws {
        let store = PersistenceController(inMemory: true)
        let book = Book(context: store.container.viewContext)
        book.title = "The Odyssey"
        let chapter = Chapter(title: "Introduction", content: "This edition follows a glassblower in Kobe.",
                              htmlContent: "", order: 0)
        let prompt = try AISummaryService.shared.bookSummaryPrompt(for: book, chapters: [chapter])
        #expect(prompt.contains(chapter.content))
        #expect(prompt.contains(LocalizationHelper.localizedString("ai.summary.book.prompt.source_policy")))
        let empty = Chapter(title: "A famous chapter", content: "Page 1", htmlContent: "", order: 0)
        #expect(throws: AISummaryError.self) {
            try AISummaryService.shared.bookSummaryPrompt(for: book, chapters: [empty])
        }
    }

    @Test @MainActor
    func guideParsingPreservesParagraphsAndKeyPoints() {
        let parsed = AISummaryService.shared.parseSummaryResponse(
            "First paragraph.\n\nSecond paragraph.\n\n• First point\n• Second point"
        )
        #expect(parsed.summary == "First paragraph.\n\nSecond paragraph.")
        #expect(parsed.keyPoints == ["First point", "Second point"])
    }

    @Test
    func skimmingSummaryReadsBothLegacyAndNewFields() throws {
        let decoder = JSONDecoder()
        let legacy = #"{"chapterTitle":"Chapter","readingGoal":"Old goal","structure":[{"label":"Old heading","insight":"Old detail"}],"keywords":["lens"],"aiNarrative":"A lamp turns."}"#
        let modern = #"{"chapterTitle":"Chapter","keywords":["lens"],"aiNarrative":"A lamp turns."}"#
        let old = try decoder.decode(SkimmingChapterSummary.self, from: Data(legacy.utf8))
        let new = try decoder.decode(SkimmingChapterSummary.self, from: Data(modern.utf8))
        #expect(old.readingGoal == "Old goal" && old.structure.count == 1)
        #expect(new.readingGoal.isEmpty && new.structure.isEmpty)
        #expect(old.aiNarrative == new.aiNarrative && old.keywords == new.keywords)
        let generated = try SkimmingModeService.shared.parseSummary(from: legacy, fallbackTitle: "Chapter")
        #expect(generated.readingGoal.isEmpty && generated.structure.isEmpty)
        #expect(generated.aiNarrative == old.aiNarrative && generated.keywords == old.keywords)
    }

    @Test @MainActor
    func skimmingPromptUsesEverySupportedLanguageWithoutLegacySections() {
        let store = PersistenceController(inMemory: true)
        let book = Book(context: store.container.viewContext)
        book.title = "Lighthouse"
        let chapter = SkimmingChapterMetadata(title: "The lens", content: "The glass lens rotates.", order: 0)
        let context = SkimmingModeService.SkimmingPromptContext(
            strategy: .fullChapterFallback, chapterContent: chapter.content, decisionReason: "test",
            originalChapterLength: chapter.content.count, cleanedChapterLength: chapter.content.count
        )
        for language in [AppLanguage.zhHans, .zhHant, .en, .ja, .ko, .hi] {
            let prompt = SkimmingModeService.shared.buildPrompt(
                book: book, chapter: chapter, context: context, language: language
            )
            #expect(prompt.contains("Use \(language.aiOutputLanguageName())."))
            #expect(prompt.contains(chapter.content))
            #expect(!prompt.contains(#""readingGoal":"#))
            #expect(!prompt.contains(#""structure":"#))
            #expect(prompt.contains("three or more meaningful paragraphs"))
        }
    }

    @Test @MainActor
    func previousGuideSurvivesFailedUpgradeAndKeepsItsKeyPoints() async throws {
        let store = PersistenceController(inMemory: true)
        let book = Book(context: store.container.viewContext)
        book.id = UUID()
        book.title = "Unreachable source"
        book.aiSummary = "Earlier guide"
        let previous = try JSONSerialization.data(withJSONObject: [
            "sourceVersion": 0,
            "keyPoints": ["Earlier point"],
            "language": AppSettings.shared.language.cacheIdentifier()
        ])
        let savedKeyPoints = String(decoding: previous, as: UTF8.self)
        book.aiKeyPoints = savedKeyPoints
        book.aiSummaryGeneratedAt = Date()
        let service = AISummaryService.shared
        #expect(service.cachedSummary(for: book) == nil)
        let fallback = try await service.generateSummary(for: book)
        #expect(fallback.summary == "Earlier guide")
        #expect(fallback.keyPoints == ["Earlier point"])
        #expect(book.aiKeyPoints == savedKeyPoints)
        #expect(service.cachedSummary(for: book) == nil)
    }

    @Test @MainActor
    func newSummaryStreamSupersedesEarlierChineseEdition() async throws {
        let store = PersistenceController(inMemory: true)
        let book = Book(context: store.container.viewContext)
        book.id = UUID()
        book.title = "Lighthouse"
        book.fileFormat = "epub"
        book.aiSummaryGeneratedAt = Date()
        let service = AISummaryService.shared

        func setCachedEdition(_ text: String, language: AppLanguage) throws {
            let details = AISummaryService.SavedGuideDetails(keyPoints: [], language: language.rawValue)
            book.aiKeyPoints = String(decoding: try JSONEncoder().encode(details), as: UTF8.self)
            book.aiSummary = text
        }

        // Replay cached guides so the two streams overlap without real network requests.
        try setCachedEdition("简体 旧摘要 还在 逐段 显示", language: .zhHans)
        var earlier = service.generateSummaryStream(for: book, language: .zhHans).makeAsyncIterator()
        let firstPart = try await earlier.next()
        #expect(firstPart?.hasPrefix("简体") == true)

        try setCachedEdition("繁體新摘要", language: .zhHant)
        var latest = ""
        for try await text in service.generateSummaryStream(for: book, language: .zhHant) {
            latest = text
        }
        while try await earlier.next() != nil {}
        #expect(latest.trimmingCharacters(in: .whitespaces) == "繁體新摘要")
        #expect(service.currentSummary == latest)
        #expect(!service.isGenerating)
        #expect(service.error == nil)
    }

    @Test @MainActor
    func readsSavedGuideAndSkimmingChapterWithoutTheSourceFile() async throws {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.container.viewContext
        let book = Book(context: context)
        book.id = UUID()
        book.title = "Lighthouse"
        book.filePath = "/missing-qa-volume/lighthouse.epub"
        book.fileFormat = "epub"
        book.fileSize = 0
        book.totalPages = 1
        book.checksum = UUID().uuidString
        book.createdAt = Date()
        book.updatedAt = book.createdAt
        book.aiSummary = "A rotating lens guides ships."
        let details = AISummaryService.SavedGuideDetails(
            keyPoints: ["A visible beam"], language: AppSettings.shared.language.cacheIdentifier()
        )
        book.aiKeyPoints = String(decoding: try JSONEncoder().encode(details), as: UTF8.self)
        book.aiSummaryGeneratedAt = Date()
        book.metadata = #"[{"title":"The lens","content":"Glass lenses turn.","order":"0"}]"#
        let chapter = try #require(SkimmingModeService.shared.chapters(from: book).first)
        let skimmingSummary = SkimmingChapterSummary(
            chapterTitle: chapter.title, readingGoal: "Understand the lens", structure: [],
            keySentences: ["Glass lenses turn."], keywords: ["lens"], inspectionQuestions: [],
            aiNarrative: "The lamp turns.", estimatedMinutes: 1
        )
        let key = SkimmingModeService.cacheKey(bookID: book.id, chapterOrder: chapter.order)
        let data = try JSONEncoder().encode([key: skimmingSummary])
        book.skimmingSummaries = String(decoding: data, as: UTF8.self)
        try context.save()
        context.refresh(book, mergeChanges: false)

        let guide = try await AISummaryService.shared.generateSummary(for: book)
        #expect(guide.summary == "A rotating lens guides ships.")
        #expect(guide.keyPoints == ["A visible beam"])
        let skim = try await SkimmingModeService.shared.generateSkimmingSummary(for: book, chapter: chapter)
        #expect(skim == skimmingSummary)

        // A response can arrive after the user has switched scripts.
        let service = SkimmingModeService.shared
        let simplified = SkimmingChapterSummary(
            chapterTitle: chapter.title, readingGoal: "", structure: [], keySentences: [],
            keywords: [], inspectionQuestions: [], aiNarrative: "灯在转动。", estimatedMinutes: 1
        )
        let traditional = SkimmingChapterSummary(
            chapterTitle: chapter.title, readingGoal: "", structure: [], keySentences: [],
            keywords: [], inspectionQuestions: [], aiNarrative: "燈在轉動。", estimatedMinutes: 1
        )
        service.store(summary: traditional, for: book, chapter: chapter, language: .zhHant)
        service.store(summary: simplified, for: book, chapter: chapter, language: .zhHans)
        #expect(service.cachedSummary(for: book, chapter: chapter, language: .zhHant) == traditional)
        #expect(service.cachedSummary(for: book, chapter: chapter, language: .zhHans) == simplified)
        // Wait for both context saves, then read the main-queue object on the main actor.
        await context.perform(schedule: .enqueued) {}
        let persisted = try #require(book.skimmingSummaries)
        let saved = try JSONDecoder().decode([String: SkimmingChapterSummary].self, from: Data(persisted.utf8))
        let hantKey = SkimmingModeService.cacheKey(bookID: book.id, chapterOrder: chapter.order, language: .zhHant)
        let hansKey = SkimmingModeService.cacheKey(bookID: book.id, chapterOrder: chapter.order, language: .zhHans)
        #expect(saved[hantKey] == traditional)
        #expect(saved[hansKey] == simplified)
    }
}

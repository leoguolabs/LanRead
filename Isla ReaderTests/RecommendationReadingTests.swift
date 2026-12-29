import CryptoKit
import Foundation
import Testing
import UIKit
@testable import LanRead

private final class DiscoverFixture: URLProtocol {
    static let guide = Data(#"{"version":1,"workID":"OL1W","language":"en","title":"Test guide","edition":"First","summary":"Overview","keyPoints":["Point"],"chapters":[{"chapterTitle":"One","aiNarrative":"Chapter one"}]}"#.utf8)
    static let digest = SHA256.hash(data: guide).map { String(format: "%02x", $0) }.joined()
    static let card = #"{"id":"OL1W","title":"Test guide","authors":["Author"],"topics":[],"readers":2,"recommendations":1,"hasSiteCover":true,"guides":{"en":"\#(digest)"}}"#
    static let hiddenCard = card.replacingOccurrences(of: "OL1W", with: "OL893414W")

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        guard let url = request.url else { return }
        let data: Data
        switch url.path {
        case "/discover/covers/OL1W.webp":
            data = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 30)).pngData { context in
                UIColor.blue.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 20, height: 30))
            }
        case "/discover/api/v1/books":
            data = Data(#"{"books":[\#(Self.card),\#(Self.hiddenCard)],"featured":[\#(Self.hiddenCard),\#(Self.card)],"total":2,"nextOffset":null}"#.utf8)
        case "/discover/data/books.json":
            data = Data("[\(Self.hiddenCard),\(Self.card)]".utf8)
        case "/discover/data/guides.json":
            data = Data(#"{"OL893414W":{"ja":"\#(Self.digest)"},"OL1W":{"en":"\#(Self.digest)"}}"#.utf8)
        case "/discover/data/catalog.json", "/discover/data/covers.json":
            data = Data("{}".utf8)
        case "/discover/api/v1/books/OL1W":
            data = Data(#"{"book":\#(Self.card),"context":null,"excerpts":[[123,"reader","2026-01-01","text"]],"sameDiscussion":false,"suggestions":[],"related":[]}"#.utf8)
        case "/discover/api/v1/guides/" + Self.digest:
            data = Self.guide
        default:
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        }
        let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }
}

struct RecommendationReadingTests {
    @Test
    func savedGuideTitleFollowsTheInterfaceWithoutTranslatingTheEdition() {
        let title = "傲慢與偏見"
        for label in ["Reading Guide", "閱讀導讀", "阅读导读", "導讀", "読書ガイド", "독서 가이드", "पठन मार्गदर्शिका"] {
            let saved = "\(title) · \(label)"
            #expect(PublishedReadingGuide.displayTitle(saved, in: .zhHant) == "傲慢與偏見 · 導讀")
            #expect(PublishedReadingGuide.displayTitle(saved, in: .en) == "傲慢與偏見 · Reading Guide")
        }
        #expect(PublishedReadingGuide.displayTitle("原書 · 附錄", in: .en) == "原書 · 附錄")
    }

    @Test
    func bundledSearchIndexIncludesTraditionalChineseTitlesAndSubtitles() throws {
        struct Index: Decodable {
            let books: [RecommendedBook]
        }

        let url = try #require(Bundle.main.url(forResource: "BookMapIndex", withExtension: "json"))
        let books = try JSONDecoder().decode(Index.self, from: Data(contentsOf: url)).books
        let habits = try #require(books.first { $0.id == "OL17930368W" })
        #expect(habits.displayTitle(in: .zhHant) == "原子習慣")
        #expect(habits.searchText.contains("原子習慣"))
        #expect(habits.searchText.contains("掌控习惯"))
        let sapiens = try #require(books.first { $0.id == "OL17075811W" })
        let subtitle = try #require(sapiens.displaySubtitle(in: .zhHant))
        #expect(subtitle.contains("人類大歷史"))
        #expect(sapiens.searchText.contains(subtitle))

        let timeMachine = try #require(books.first { $0.id == "OL52267W" })
        #expect(timeMachine.displayTitle(in: .zhHant) == "時間機器")
        let orwell = try #require(books.first { $0.id == "OL1168083W" })
        #expect(orwell.searchText.contains("1984"))
        #expect(orwell.searchText.contains("一九八四"))
    }

    @Test
    func bundledResultsAreAvailableBeforeTheNetworkAndNeverClaimGuideAvailability() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [DiscoverFixture.self]
        let api = RecommendationAPI(site: URL(string: "https://example.test/discover/")!,
                                    session: URLSession(configuration: configuration))
        defer { api.session.invalidateAndCancel() }

        let preview = try await api.searchPreview("原子習慣")
        let book = try #require(preview?.books.first { $0.id == "OL17930368W" })
        #expect(!book.hasGuideMetadata && book.guides.isEmpty)
        let first = try await api.searchPreview("the")
        #expect(first?.nextOffset == 60)
        let more = try await api.searchPreview("the", limit: 120)
        #expect(more?.books.count == 120)
        #expect(more?.books.prefix(60).map(\.id) == first?.books.map(\.id))
        let map = try await RecommendationAPI.bundledBookMap()
        let results = await map?.search("傲慢與偏見")
        #expect(results?.first?.id == "OL66554W")

        // A successful refresh must replace the preview, even for the same query.
        let updated = try await api.page(search: "原子習慣", readyOnly: false, offset: 0)
        #expect(updated.total == 0)
        let ready = try await api.page(search: "", readyOnly: true, offset: 0)
        #expect(ready.books.map(\.id) == ["OL1W"])
        #expect(try await api.searchPreview("原子習慣") == nil)
    }

    @Test
    func adFreeGuideCreditsFollowTheDownloadedEdition() throws {
        let previous = try #require(FreeGuidePolicy.shared)
        for (workID, oldSource) in previous.works {
            let current = try #require(FreeGuidePolicy.credits(for: workID, summary: nil))
            let newSource = try #require(current.works[workID])
            #expect(newSource.license == "CC BY-SA 4.0")
            #expect(current.messages.keys.sorted() == previous.messages.keys.sorted())
            for source in [newSource, oldSource] {
                let summary = "Overview\n\nCredit\n\(source.sourceURL.absoluteString)"
                let credits = FreeGuidePolicy.credits(for: workID, summary: summary)
                #expect(credits?.works[workID]?.sourceURL == source.sourceURL)
                #expect(FreeGuidePolicy.overview(summary, workID: workID) == "Overview")
            }
            let unmatched = "Overview\n\nCredit from another edition"
            #expect(FreeGuidePolicy.credits(for: workID, summary: unmatched) == nil)
            #expect(FreeGuidePolicy.overview(unmatched, workID: workID) == unmatched)
        }
    }

    @Test
    func restrictedBooksRemainDiscoverableButDoNotCountAsReadyOrFeatured() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [DiscoverFixture.self]
        let api = RecommendationAPI(site: URL(string: "https://example.test/discover/")!,
                                    session: URLSession(configuration: configuration))
        defer { api.session.invalidateAndCancel() }

        let all = try await api.page(search: "", readyOnly: false, offset: 0)
        #expect(all.total == 2 && all.books.count == 2)
        #expect(all.featured.map(\.id) == ["OL1W"])
        let hidden = try #require(all.books.first { $0.id == "OL893414W" })
        #expect(hidden.hasSiteCover && hidden.guides.isEmpty)
        #expect(GuideSelection.resolve(hidden.guides, preferred: "en") == nil)
        let search = try await api.page(search: "Test", readyOnly: false, offset: 0)
        #expect(search.total == 2 && search.books.first?.guides.isEmpty == true)
        for query in ["", "Test"] {
            let ready = try await api.page(search: query, readyOnly: true, offset: 0)
            #expect(ready.books.map(\.id) == ["OL1W"])
            #expect(ready.total == 1 && ready.nextOffset == nil)
        }
    }

    @Test @MainActor
    func restrictedDownloadsStayPrivateWithoutDeletingReadingDataOrAffectingImports() async throws {
        let store = PersistenceController(inMemory: true)
        let context = store.container.viewContext
        let book = Book(context: context)
        let item = LibraryItem(context: context)
        item.book = book
        let visible = GuideRestrictions.visibleLibraryItems
        #expect(GuideRestrictions.hiddenWorkIDs.count == 21)
        for work in GuideRestrictions.hiddenWorkIDs {
            for language in AppLanguage.allCases where language != .system {
                book.id = RecommendationCatalog.libraryID(workID: work, language: language.rawValue)
                book.fileFormat = PublishedReadingGuide.fileFormat
                #expect(GuideRestrictions.isHidden(book))
                #expect(!visible.evaluate(with: item))
                book.fileFormat = "epub"
                #expect(!GuideRestrictions.isHidden(book))
                #expect(visible.evaluate(with: item))
            }
        }

        let card = try JSONDecoder().decode(RecommendedBook.self, from: Data(DiscoverFixture.hiddenCard.utf8))
        let selection = GuideSelection(language: "en", digest: DiscoverFixture.digest)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("guide.json")
        let json = String(decoding: DiscoverFixture.guide, as: UTF8.self).replacingOccurrences(of: "OL1W", with: card.id)
        try Data(json.utf8).write(to: file)
        book.fileFormat = PublishedReadingGuide.fileFormat
        book.id = RecommendationCatalog.libraryID(workID: card.id, language: selection.language)
        book.checksum = selection.digest
        book.filePath = file.lastPathComponent
        book.aiSummary = "Previously saved summary"
        book.aiSummaryGeneratedAt = Date()
        book.metadata = #"[{"title":"Chapter","content":"Saved text","order":"0"}]"#
        book.skimmingSummaries = #"{"0":{"chapterTitle":"One","aiNarrative":"Chapter one"}}"#
        let progress = ReadingProgress(context: context)
        progress.book = book
        progress.currentPage = 5
        let note = Highlight(context: context)
        note.book = book
        note.note = "Private note"
        #expect(ReadingReminderCoordinator.mostRecentlyReadBook(in: [progress]) == nil)
        #expect(AISummaryService.shared.cachedSummary(for: book) == nil)
        #expect(SkimmingModeService.shared.publishedSummaries(for: book).isEmpty)
        #expect(throws: URLError.self) { try SkimmingModeService.shared.chapters(from: book) }
        #expect(throws: URLError.self) { try PublishedReadingGuide.read(from: file) }
        await #expect(throws: URLError(.resourceUnavailable)) {
            try await RecommendationCatalog.open(card, selection: selection, in: context, booksDirectory: directory)
        }
        #expect(progress.currentPage == 5 && note.note == "Private note")
        #expect(!book.isDeleted && !item.isDeleted && book.aiSummary != nil)
        #expect(try Data(contentsOf: file) == Data(json.utf8))
    }

    @Test @MainActor
    func permanentlyFreeGuidesSkipAdsBeforeLoadingSavedFiles() throws {
        let policy = try #require(FreeGuidePolicy.shared)
        #expect(policy.works.count == 29)
        #expect(Set(policy.messages.keys) == ["zh-Hans", "zh-Hant", "en", "ja", "ko", "hi"])
        let store = PersistenceController(inMemory: true)
        let book = Book(context: store.container.viewContext)
        book.fileFormat = PublishedReadingGuide.fileFormat
        for workID in policy.works.keys {
            for language in policy.messages.keys {
                book.id = RecommendationCatalog.libraryID(workID: workID, language: language)
                #expect(FreeGuidePolicy.workID(for: book) == workID)
                #expect(FreeGuidePolicy.isPermanentlyFree(book))
                #expect(!AppSettings.shared.adsEnabled(for: book))
            }
        }
        book.id = RecommendationCatalog.libraryID(workID: "OL1W", language: "en")
        #expect(!FreeGuidePolicy.isPermanentlyFree(book))
        #expect(AppSettings.shared.adsEnabled(for: book) == AppSettings.shared.areAdsEnabled)
    }

    @Test @MainActor
    func browsingUsesNetworkAndOnlyReadingCreatesAnOfflineLibraryEntry() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [DiscoverFixture.self]
        let api = RecommendationAPI(site: URL(string: "https://example.test/discover/")!,
                                    session: URLSession(configuration: configuration))
        defer { api.session.invalidateAndCancel() }
        #expect(RecommendationAPI.live.session.configuration.urlCache == nil)
        for name in ["RecommendationStarter.json", "books.json", "covers", "context", "discussions", "co-index.json"] {
            #expect(Bundle.main.url(forResource: name, withExtension: nil) == nil)
        }
        let store = PersistenceController(inMemory: true)
        let context = store.container.viewContext
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }

        let page = try await api.page(search: "", readyOnly: false, offset: 0)
        let item = try #require(page.books.first)
        let details = try await api.details(for: item.id)
        #expect(details.book.id == item.id)
        #expect(details.excerpts.first?.url.absoluteString == "https://news.ycombinator.com/item?id=123")
        #expect(try context.count(for: Book.fetchRequest()) == 0)
        #expect(!FileManager.default.fileExists(atPath: directory.path))

        let selection = try #require(GuideSelection.resolve(item.guides, preferred: "en"))
        let offlineVersion = GuideSelection(language: "en", digest: String(repeating: "0", count: 64))
        await #expect(throws: URLError.self) {
            try await RecommendationCatalog.open(item, selection: offlineVersion, in: context, booksDirectory: directory, api: api)
        }
        #expect(try context.count(for: Book.fetchRequest()) == 0)
        let artwork = await api.coverData(for: item)
        #expect(artwork != nil)
        let book = try await RecommendationCatalog.open(item, selection: selection, in: context, booksDirectory: directory, api: api)
        let file = directory.appendingPathComponent(book.filePath)
        #expect(book.coverImageData == artwork)
        // A pre-update library entry has a guide file but no artwork.
        book.coverImageData = nil
        book.filePath = file.path
        try context.save()
        await RecommendationCatalog.restoreCoverIfNeeded(for: book, api: api)
        context.refresh(book, mergeChanges: false)
        #expect(book.coverImageData == artwork)
        book.filePath = file.lastPathComponent
        let guide = try PublishedReadingGuide.read(from: file)
        let chapters = try SkimmingModeService.shared.chapters(from: book)
        #expect(chapters.map(\.title) == guide.readerMetadata(author: book.author).tocItems.map(\.title))
        #expect(SkimmingModeService.shared.publishedSummaries(for: book)[0] == guide.chapters[0])
        #expect(AISummaryService.shared.cachedSummary(for: book, language: .hi)?.summary == guide.summary)
        let cacheUsage = await CacheCleanupService.shared.currentUsage(context: context)
        #expect(cacheUsage.aiSummaryBytes == 0 && cacheUsage.skimmingSummaryBytes == 0)

        let note = Highlight(context: context)
        note.id = UUID()
        note.note = "My note"
        note.startPosition = #"{"chapterIndex":0,"pageIndex":0}"#
        note.endPosition = note.startPosition
        note.selectedText = "Chapter one"
        note.pageNumber = 1
        note.colorHex = "FFFF00"
        note.createdAt = Date()
        note.updatedAt = Date()
        note.book = book
        book.readingProgress?.currentPage = 3
        try context.save()
        let reopened = try await RecommendationCatalog.open(item, selection: offlineVersion, in: context, booksDirectory: directory, api: api)
        #expect(reopened.objectID == book.objectID && reopened.checksum == selection.digest)
        #expect(reopened.readingProgress?.currentPage == 3 && note.book.objectID == reopened.objectID)
        #expect(try context.count(for: Book.fetchRequest()) == 1)
    }

    @Test
    func interfaceLabelsAreAvailableBeforeTheNetworkResponds() {
        for language in AppLanguage.allCases where language != .system {
            #expect(BooklistCopy(language: language)["homeSource"].contains("Hacker News"))
            #expect(BooklistCopy(language: language)["details"] != "details")
        }
    }

    @Test
    func recommendationURLsOnlyAcceptACatalogWorkAndPickAvailableGuideLanguages() {
        #expect(RecommendationCatalog.workID(from: URL(string: "lanread://recommendation/OL88800W?lang=en&read=2")!) == "OL88800W")
        #expect(RecommendationCatalog.workID(from: URL(string: "lanread://recommendation/nested/OL88800W")!) == nil)
        #expect(RecommendationCatalog.workID(from: URL(string: "lanread://continue-reading")!) == nil)
        #expect(GuideSelection.resolve(["en": "../bad"], preferred: "en") == nil)
        let digest = String(repeating: "a", count: 64)
        #expect(GuideSelection.resolve(["en": digest], preferred: "ja")?.language == "en")
    }
}

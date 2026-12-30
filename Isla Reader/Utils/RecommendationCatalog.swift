import CoreData
import CryptoKit
import Foundation
import UIKit

struct RecommendedBook: Decodable, Identifiable, Hashable {
    let id: String
    let title: String
    let zh: String?
    let zhHant: String?
    let subtitleHant: String?
    let authors: [String]
    let topics: [String]
    let readers: Int
    let recommendations: Int
    let year: Int?
    private var guideVersions: [String: String]?
    private var siteCover: Bool?
    var isGuideHidden: Bool { GuideRestrictions.hiddenWorkIDs.contains(id) }
    var hasGuideMetadata: Bool { guideVersions != nil }
    var guides: [String: String] { isGuideHidden ? [:] : (guideVersions ?? [:]) }
    var hasSiteCover: Bool { siteCover == true }
    let cover: Int?
    let openLibraryCover: Int?
    let coverArtwork: RecommendationCoverArtwork?
    let subtitle: String?
    let mentions: Int?
    let score: Int?
    let periodCount: Int?
    let aliases: [String]?

    private enum CodingKeys: String, CodingKey {
        case id, title, zh, zhHant, subtitleHant, authors, topics, readers, recommendations, year, cover, openLibraryCover
        case coverArtwork, subtitle, mentions, score, periodCount, aliases
        case guideVersions = "guides"
        case siteCover = "hasSiteCover"
    }

    // Static Discover datasets publish guide and cover availability separately.
    mutating func apply(_ assets: DiscoveryAssets) {
        guideVersions = assets.guides[id] ?? [:]
        siteCover = assets.covers.contains(id)
    }

    var searchText: String {
        let titles = [title, zh, zhHant, subtitle, subtitleHant].compactMap { $0 }
        let fields = titles + authors + (aliases ?? [])
        return BookMap.normalized(fields.joined(separator: " "))
    }

    var remoteCoverURLs: [URL] {
        if let image = coverArtwork?.image, image.scheme == "https" { return [image] }
        guard let coverID = openLibraryCover ?? cover, coverID > 0 else { return [] }
        let library = "https://covers.openlibrary.org/b/id/\(coverID)-M.jpg?default=false"
        let sources = openLibraryCover != nil ? [library] : [
            "https://covers.hackerbooks.org/p/\(coverID).webp",
            "https://hackerbooks.qiaomu.ai/covers/\(coverID).webp",
            library
        ]
        return sources.compactMap { URL(string: $0) }
    }

    func displayTitle(in language: AppLanguage) -> String {
        switch language.resolved() {
        case .zhHans: return zh ?? title
        case .zhHant: return zhHant ?? title
        default: return title
        }
    }

    func displaySubtitle(in language: AppLanguage) -> String? {
        switch language.resolved() {
        case .zhHans: return subtitle
        case .zhHant: return subtitleHant
        default: return nil
        }
    }
}

struct RecommendationCoverArtwork: Decodable, Hashable {
    let image: URL?
    let page: URL
    let credit: String
}

struct RecommendationPage: Decodable {
    let books: [RecommendedBook]
    let featured: [RecommendedBook]
    let total: Int
    let nextOffset: Int?
}

/// Cache public catalog data only. Never key a cache, URL or log entry by the reader's text.
private actor CatalogSearch {
    private struct Row {
        let book: RecommendedBook
        let text: String
    }

    private var rows = [Row]()
    private var refreshed = Date.distantPast
    private var loading: Task<[Row], Error>?

    private var isCurrent: Bool { Date().timeIntervalSince(refreshed) < 300 }

    // The bundled titles are searchable before the first online refresh. They
    // carry no guide availability, so never use them for the ready-only filter.
    func preview(search: String, limit: Int) throws -> RecommendationPage? {
        guard !isCurrent, !search.isEmpty, limit > 0 else { return nil }
        try Task.checkCancellation()
        if rows.isEmpty || refreshed != .distantPast {
            rows = RecommendationAPI.bundledBooks.map { Row(book: $0, text: $0.searchText) }
            refreshed = .distantPast
        }
        guard !rows.isEmpty else { return nil }
        return try filter(rows, search: search, readyOnly: false, offset: 0, limit: limit)
    }

    private func index(using api: RecommendationAPI) async throws -> [Row] {
        if isCurrent { return rows }
        if let loading { return try await loading.value }
        let task = Task {
            try await api.searchBooks().map { Row(book: $0, text: $0.searchText) }
        }
        loading = task
        defer { loading = nil }
        rows = try await task.value
        refreshed = Date()
        return rows
    }

    func page(using api: RecommendationAPI, search: String, readyOnly: Bool, offset: Int, limit: Int) async throws -> RecommendationPage {
        let catalog = try await index(using: api)
        return try filter(catalog, search: search, readyOnly: readyOnly, offset: offset, limit: limit)
    }

    private func filter(_ catalog: [Row], search: String, readyOnly: Bool, offset: Int, limit: Int) throws -> RecommendationPage {
        try Task.checkCancellation()
        let terms = Set(BookMap.normalized(search).split(whereSeparator: \.isWhitespace).map(String.init))
        var books = [RecommendedBook]()
        var total = 0
        for row in catalog {
            if readyOnly && row.book.guides.isEmpty { continue }
            guard terms.allSatisfy({ row.text.contains($0) }) else { continue }
            if total >= offset && books.count < limit { books.append(row.book) }
            total += 1
        }
        let next = offset + books.count
        return RecommendationPage(books: books, featured: [], total: total, nextOffset: next < total ? next : nil)
    }
}

struct RecommendationAPI {
    static let searchPageSize = 60
    private let searchCatalog = CatalogSearch()

    static let live: Self = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        return Self(site: SecureServerConfig.discoverySiteURL, session: URLSession(configuration: configuration))
    }()

    let site: URL
    let session: URLSession

    func data(from url: URL) async throws -> Data {
        // Retry one interrupted GET. Never retry an invalid request or a missing book.
        for attempt in 0...1 {
            try Task.checkCancellation()
            do {
                let (data, response) = try await session.data(from: url)
                guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
                if http.statusCode == 200 { return data }
                if http.statusCode == 404 { throw URLError(.resourceUnavailable) }
                guard attempt == 0, [502, 503, 504].contains(http.statusCode) else {
                    throw URLError(.badServerResponse)
                }
            } catch let error as URLError {
                guard attempt == 0, [.timedOut, .networkConnectionLost, .cannotConnectToHost, .cannotFindHost].contains(error.code)
                else { throw error }
            }
            try await Task.sleep(nanoseconds: 600_000_000)
        }
        throw URLError(.badServerResponse)
    }

    private func endpoint(_ path: String) -> URL {
        site.appendingPathComponent("api/v1/" + path)
    }

    func searchPreview(_ query: String, limit: Int = searchPageSize) async throws -> RecommendationPage? {
        try await searchCatalog.preview(search: query.trimmingCharacters(in: .whitespacesAndNewlines), limit: limit)
    }

    func page(search: String, readyOnly: Bool, offset: Int, searchLimit: Int = searchPageSize) async throws -> RecommendationPage {
        guard offset >= 0, searchLimit > 0 else { throw URLError(.badURL) }
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        // Filter the complete public index before counting or paginating. The
        // website's ready-only results include works unavailable in the app.
        if readyOnly || !query.isEmpty {
            return try await searchCatalog.page(using: self, search: query, readyOnly: readyOnly,
                                                offset: offset, limit: searchLimit)
        }
        var parts = URLComponents(url: endpoint("books"), resolvingAgainstBaseURL: false)
        parts?.queryItems = [URLQueryItem(name: "ready", value: "false"),
                             URLQueryItem(name: "offset", value: String(offset))]
        guard let url = parts?.url else { throw URLError(.badURL) }
        let page = try await JSONDecoder().decode(RecommendationPage.self, from: data(from: url))
        return RecommendationPage(books: page.books, featured: page.featured.filter { !$0.guides.isEmpty },
                                  total: page.total, nextOffset: page.nextOffset)
    }

    func details(for workID: String) async throws -> RecommendationBookDetails {
        try await JSONDecoder().decode(RecommendationBookDetails.self, from: data(from: endpoint("books/" + workID)))
    }

    func coverURLs(for book: RecommendedBook) -> [URL] {
        let siteCover = site.appendingPathComponent("covers/\(book.id).webp")
        return (book.hasSiteCover ? [siteCover] : []) + book.remoteCoverURLs
    }

    private static let covers: NSCache<NSURL, NSData> = {
        let cache = NSCache<NSURL, NSData>()
        cache.totalCostLimit = 16 * 1024 * 1024
        return cache
    }()

    func cachedCover(for book: RecommendedBook) -> Data? {
        for url in coverURLs(for: book) {
            if let data = Self.covers.object(forKey: url as NSURL) { return data as Data }
        }
        return nil
    }

    func coverData(for book: RecommendedBook) async -> Data? {
        if let cached = cachedCover(for: book) { return cached }
        for url in coverURLs(for: book) {
            guard !Task.isCancelled else { return nil }
            if let data = try? await data(from: url), let image = UIImage(data: data) {
                let bytes = image.cgImage.map { $0.bytesPerRow * $0.height } ?? data.count
                Self.covers.setObject(data as NSData, forKey: url as NSURL, cost: bytes)
                return data
            }
        }
        return nil
    }

    func guide(_ digest: String) async throws -> Data {
        try await data(from: endpoint("guides/" + digest))
    }
}

struct PublishedReadingGuide: Decodable {
    static let fileFormat = "lanread-guide"

    // Saved editions include the interface label that was current when they were added.
    // Keep the guide's own title and language intact when the interface changes.
    private static let savedTitleSuffixes = AppLanguage.allCases.filter { $0 != .system }.map {
        String(format: LocalizationHelper.localizedString("recommendations.guide.title", language: $0), "")
    } + [" · 閱讀導讀"]

    static func displayTitle(_ savedTitle: String, in language: AppLanguage) -> String {
        guard let suffix = savedTitleSuffixes.first(where: { !$0.isEmpty && savedTitle.hasSuffix($0) }) else {
            return savedTitle
        }
        let title = String(savedTitle.dropLast(suffix.count))
        let format = LocalizationHelper.localizedString("recommendations.guide.title", language: language)
        return String(format: format, title)
    }

    let version: Int
    let workID: String
    let title: String
    let language: String
    let edition: String
    let basis: String?
    let summary: String
    let keyPoints: [String]
    let chapters: [SkimmingChapterSummary]

    static func chapterContent(
        _ chapter: SkimmingChapterSummary, copy: BooklistCopy
    ) -> (paragraphs: [String], html: String) {
        var paragraphs: [String] = []
        var body = ""

        func appendSection(_ items: [String], heading: String? = nil) {
            let entries = items.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            guard !entries.isEmpty else { return }
            if let heading {
                paragraphs.append(heading)
                body += "<h2>\(Self.escapeHTML(heading))</h2>"
            }
            for entry in entries {
                paragraphs.append(entry)
                body += "<p>\(Self.escapeHTML(entry))</p>"
            }
        }

        appendSection([chapter.aiNarrative])
        appendSection(chapter.structure.map { "\($0.label) — \($0.insight)" })
        appendSection(chapter.keySentences, heading: copy["keyPoints"])
        let keywords = chapter.keywords.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        if let explanations = chapter.keywordExplanations, !explanations.isEmpty, !keywords.isEmpty {
            let heading = copy["readerKeywords"]
            paragraphs.append(heading)
            body += "<h2>\(Self.escapeHTML(heading))</h2>"
            for term in keywords {
                let explanation = explanations[term]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let detail = explanation.isEmpty ? "" : "　" + explanation
                paragraphs.append(term + detail)
                body += "<p><strong>\(Self.escapeHTML(term))</strong>\(Self.escapeHTML(detail))</p>"
            }
        } else {
            appendSection([keywords.joined(separator: " · ")], heading: copy["readerKeywords"])
        }
        appendSection(chapter.inspectionQuestions, heading: copy["questions"])

        return (paragraphs, body)
    }

    func readerMetadata(author: String?, rightsCopy: BooklistCopy? = nil) -> EPubMetadata {
        let copy = rightsCopy ?? BooklistCopy(language: AppLanguage(rawValue: language) ?? .system)
        let readingChapters = chapters.enumerated().map { index, chapter in
            let content = Self.chapterContent(chapter, copy: copy)
            var body = content.html

            if let rightsCopy {
                let rights = GuideRights(copy: rightsCopy, title: title, author: author,
                                         workID: workID, language: language, read: String(index + 1),
                                         chapterTitle: chapter.chapterTitle, summary: summary)
                if let guide = rights.freeGuide {
                    let source = guide.source
                    let notice = guide.notice
                    body += """
                    <hr><p><strong>\(Self.escapeHTML(notice.access))</strong></p>
                    <p>\(Self.escapeHTML(notice.changes)) \(Self.escapeHTML(source.credit))</p>
                    <p><a href="\(Self.escapeHTML(source.sourceURL.absoluteString))">\(Self.escapeHTML(source.title))</a></p>
                    """
                    if source.license.contains("-SA ") {
                        body += "<p>\(Self.escapeHTML(notice.shareAlike))</p>"
                    }
                    body += """
                    <p><a rel="license" href="\(Self.escapeHTML(source.licenseURL.absoluteString))">\(Self.escapeHTML(source.license))</a></p>
                    """
                }
                let href = Self.escapeHTML(rights.mailURL.absoluteString)
                body += """
                <hr><p><small>\(Self.escapeHTML(rights.notice))</small></p>
                <p><a href="\(href)">\(Self.escapeHTML(rights.report)) · \(GuideRights.email)</a></p>
                """
            }
            return Chapter(title: chapter.chapterTitle, content: content.paragraphs.joined(separator: "\n\n"),
                           htmlContent: "<h1>\(Self.escapeHTML(chapter.chapterTitle))</h1>" + body,
                           order: index, sourceHref: "chapter-\(index).xhtml")
        }
        let toc = readingChapters.map {
            TOCItem(title: $0.title, href: "chapter-\($0.order).xhtml", level: 0, chapterIndex: $0.order)
        }
        return EPubMetadata(title: title, author: author, language: language, coverImageData: nil,
                            chapters: readingChapters, tocItems: toc, totalPages: chapters.count, resourcesBaseURL: nil)
    }

    private static func escapeHTML(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    static func read(from url: URL) throws -> Self {
        let guide = try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
        guard !GuideRestrictions.hiddenWorkIDs.contains(guide.workID) else { throw URLError(.resourceUnavailable) }
        return guide
    }
}

struct GuideSelection: Equatable {
    let language: String
    let digest: String

    static func resolve(_ versions: [String: String]?, preferred: String) -> Self? {
        guard let versions else { return nil }
        let fallback = preferred == "zh-Hant" ? ["zh-Hans", "en"] : ["en", "zh-Hans"]
        for language in [preferred] + fallback + versions.keys.sorted() {
            if let digest = versions[language], digest.count == 64,
               digest.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }) {
                return Self(language: language, digest: digest)
            }
        }
        return nil
    }
}

struct RecommendationCatalog {
    static func libraryID(workID: String, language: String) -> UUID {
        // Each work/language has one library entry. A revised guide keeps its bookmarks and progress.
        let identifier = SHA256.hash(data: Data("lanread-guide/\(workID)/\(language)".utf8))
        var bytes = Array(identifier.prefix(16))
        bytes[6] = (bytes[6] & 15) | 0x80
        bytes[8] = (bytes[8] & 63) | 0x80
        return bytes.withUnsafeBytes { UUID(uuid: $0.loadUnaligned(as: uuid_t.self)) }
    }

    // Older builds saved Discover pages here. User-selected guides live separately in Books.
    static func discardLegacyBrowseCache() {
        let cache = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("RecommendationCatalog", isDirectory: true)
        if FileManager.default.fileExists(atPath: cache.path) {
            do { try FileManager.default.removeItem(at: cache) }
            catch { DebugLogger.warning("Discover cache cleanup: \(error.localizedDescription)") }
        }
    }

    static func workID(from url: URL) -> String? {
        guard url.scheme?.lowercased() == "lanread", url.host?.lowercased() == "recommendation",
              url.pathComponents.count == 2 else { return nil }
        let id = url.lastPathComponent
        return id.range(of: #"^OL[0-9]+W$"#, options: .regularExpression) == nil ? nil : id
    }

    // Only read the identifier from older guide files, which can contain thousands of chapters.
    private struct GuideIdentity: Decodable {
        let workID: String
    }

    static func savedWorkID(from file: URL) async throws -> String {
        try await Task.detached(priority: .utility) {
            try JSONDecoder().decode(GuideIdentity.self, from: Data(contentsOf: file)).workID
        }.value
    }

    @MainActor
    static func restoreCoverIfNeeded(for book: Book, api: RecommendationAPI = .live) async {
        guard book.fileFormat == PublishedReadingGuide.fileFormat, book.coverImageData == nil,
              let file = BookFileLocator.resolveFileURL(from: book.filePath)?.url else { return }
        do {
            let workID = try await savedWorkID(from: file)
            try Task.checkCancellation()
            guard workID.range(of: #"^OL[0-9]+W$"#, options: .regularExpression) != nil else { return }
            let item = try await api.details(for: workID).book
            guard item.id == workID, let data = await api.coverData(for: item),
                  !Task.isCancelled, !book.isDeleted, let context = book.managedObjectContext,
                  book.coverImageData == nil else { return }
            book.coverImageData = data
            try context.save()
        } catch {
            if !Task.isCancelled {
                DebugLogger.warning("Discover: could not restore guide cover: \(error.localizedDescription)")
            }
        }
    }

    @MainActor
    static func open(_ item: RecommendedBook, selection: GuideSelection, in viewContext: NSManagedObjectContext,
                     booksDirectory: URL? = BookFileLocator.booksDirectory(), api: RecommendationAPI = .live) async throws -> Book {
        // Check before both the saved-edition shortcut and the network fallback.
        guard !item.isGuideHidden else { throw URLError(.resourceUnavailable) }
        guard let directory = booksDirectory else { throw CocoaError(.fileWriteUnknown) }
        let bookID = libraryID(workID: item.id, language: selection.language)
        let query = Book.fetchRequest()
        query.predicate = NSPredicate(format: "id == %@ AND fileFormat == %@", bookID as NSUUID, PublishedReadingGuide.fileFormat)
        query.fetchLimit = 1
        let savedEdition = try viewContext.fetch(query).first.flatMap { book in
            FileManager.default.isReadableFile(atPath: directory.appendingPathComponent(book.filePath).path) ? book : nil
        }
        if let savedEdition, savedEdition.checksum == selection.digest { return savedEdition }

        let data: Data
        let guide: PublishedReadingGuide
        let digest = selection.digest
        do {
            data = try await api.guide(digest)
            try Task.checkCancellation()
            let actualDigest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            guard actualDigest == digest else { throw URLError(.cannotDecodeContentData) }
            guide = try JSONDecoder().decode(PublishedReadingGuide.self, from: data)
            guard guide.version == 1, guide.workID == item.id, guide.language == selection.language,
                  !guide.chapters.isEmpty, !guide.summary.isEmpty else { throw URLError(.cannotParseResponse) }
        } catch {
            try Task.checkCancellation()
            if let savedEdition, !savedEdition.isDeleted {
                DebugLogger.warning("Recommendations: opening the saved guide after refresh failed")
                return savedEdition
            }
            throw error
        }

        let metadata = guide.readerMetadata(author: item.authors.joined(separator: ", "))
        let encoder = JSONEncoder()
        let chapterJSON = String(decoding: try encoder.encode(metadata.chapters.map {
            ["title": $0.title, "content": $0.content, "order": String($0.order)]
        }), as: UTF8.self)
        let summaries = Dictionary(uniqueKeysWithValues: guide.chapters.enumerated().map { (String($0.offset), $0.element) })
        let savedSummaries = String(decoding: try encoder.encode(summaries), as: UTF8.self)
        let keyPoints = String(decoding: try encoder.encode(guide.keyPoints), as: UTF8.self)
        let title = String(format: NSLocalizedString("recommendations.guide.title", comment: ""), guide.title)
        guard let coordinator = viewContext.persistentStoreCoordinator else { throw CocoaError(.fileWriteUnknown) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let filename = "guide-\(bookID.uuidString)-\(digest).json"
        let file = directory.appendingPathComponent(filename)
        let context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        context.persistentStoreCoordinator = coordinator
        let existing = try context.fetch(query).first
        let previousPath = existing?.filePath
        try data.write(to: file, options: .atomic)
        func configure(_ book: Book) {
            book.id = bookID
            book.fileFormat = PublishedReadingGuide.fileFormat
            book.title = title
            if let cover = api.cachedCover(for: item) { book.coverImageData = cover }
            book.aiSummary = guide.summary
            book.aiKeyPoints = keyPoints
            book.aiSummaryGeneratedAt = Date()
            book.skimmingSummaries = savedSummaries
        }
        let book: Book
        do {
            if let existing {
                existing.filePath = filename
                existing.checksum = digest
                existing.fileSize = Int64(data.count)
                existing.metadata = chapterJSON
                existing.totalPages = Int32(metadata.totalPages)
                existing.updatedAt = Date()
                configure(existing)
                try context.save()
                book = existing
            } else {
                book = try BookImportService.insertBook(metadata: metadata, chapterJSON: chapterJSON,
                    fileName: filename, fileSize: Int64(data.count), checksum: digest,
                    context: context, configure: configure)
            }
        } catch {
            if previousPath != filename { try? FileManager.default.removeItem(at: file) }
            throw error
        }
        if let previousPath, previousPath != filename, previousPath.hasPrefix("guide-\(bookID.uuidString)-"),
           previousPath == URL(fileURLWithPath: previousPath).lastPathComponent {
            try? FileManager.default.removeItem(at: directory.appendingPathComponent(previousPath))
        }
        guard let saved = try viewContext.existingObject(with: book.objectID) as? Book else { throw CocoaError(.managedObjectReferentialIntegrity) }
        viewContext.refresh(saved, mergeChanges: true)
        return saved
    }
}

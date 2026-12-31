import Foundation

struct JournalArticle: Codable, Identifiable, Equatable {
    let title: String
    let url: URL
    let publishedOn: String?
    let popularURL: URL?

    var id: URL { url }
}

struct JournalSource: Decodable, Identifiable {
    enum Topic: String, CaseIterable, Decodable {
        case history, humanities, art, science, technology, business, culture, design, psychology, nature, food

        var title: String { LocalizationHelper.localizedString("journal.topic." + rawValue) }
    }

    enum Kind: String, Decodable {
        case newsletter, blog

        var title: String { LocalizationHelper.localizedString("journal.kind." + rawValue) }
    }

    struct ReaderSurvey: Decodable {
        let year: Int
        let percentAtLeastEightOutOfTen: Int
        let url: URL
    }

    let survey: ReaderSurvey?
    let id: String
    let name: String
    let author: String
    let topic: Topic
    let kind: Kind
    let url: URL
    let subscribers: Int?
    let readers: Int?
    let ratingPercent: Double?
    let ratingCount: Int?
    let evidenceURL: URL
    let licenseURL: URL?
    var withdrawnURLs: Set<URL>?
    let verifiedOn: String
    var articles: [JournalArticle]

    var approval: Double? {
        guard let ratingPercent, (0...100).contains(ratingPercent),
              let ratingCount, ratingCount >= 100 else { return nil }
        return ratingPercent
    }

    func accepts(_ article: JournalArticle) -> Bool {
        guard withdrawnURLs?.contains(article.url) != true,
              let host = article.url.host?.lowercased(), let origin = url.host?.lowercased() else { return false }
        if let evidence = article.popularURL {
            guard JournalCatalog.isPublicLink(evidence), evidence.host == article.url.host else { return false }
        }
        let domain = origin.hasPrefix("www.") ? String(origin.dropFirst(4)) : origin
        return (host == domain || host == "www." + domain)
            && JournalCatalog.isPublicLink(article.url)
            && !article.title.isEmpty && article.title.count <= 500
    }
}

struct JournalLibrary: Codable {
    var following: Set<String> = []
    // Keep link metadata when an item rotates out of its publisher's feed.
    var bookmarks: [String: [JournalArticle]] = [:]

    mutating func toggleFollow(_ id: String) {
        if !following.insert(id).inserted { following.remove(id) }
    }

    mutating func toggleBookmark(_ article: JournalArticle, in sourceID: String) {
        var saved = bookmarks[sourceID] ?? []
        if let index = saved.firstIndex(where: { $0.id == article.id }) {
            saved.remove(at: index)
        } else {
            saved.insert(article, at: 0)
        }
        bookmarks[sourceID] = saved.isEmpty ? nil : saved
    }
}

struct JournalCatalog: Decodable {
    let sources: [JournalSource]

    static func isPublicLink(_ url: URL) -> Bool {
        guard let host = url.host, host.contains("."), host.last?.isLetter == true else { return false }
        return url.scheme == "https" && url.user == nil && url.password == nil
            && url.port == nil && url.absoluteString.count <= 2048
    }

    static func decode(_ data: Data) throws -> Self {
        guard data.count <= 1_000_000 else { throw URLError(.dataLengthExceedsMaximum) }
        let catalog = try JSONDecoder().decode(Self.self, from: data)
        var ids = Set<String>()
        for source in catalog.sources {
            if let survey = source.survey {
                guard isPublicLink(survey.url), source.url.host == survey.url.host,
                      (0...100).contains(survey.percentAtLeastEightOutOfTen)
                else { throw URLError(.cannotParseResponse) }
            }
            guard !source.id.isEmpty, ids.insert(source.id).inserted,
                  !source.name.isEmpty, !source.author.isEmpty,
                  isPublicLink(source.url), isPublicLink(source.evidenceURL),
                  source.licenseURL.map(isPublicLink) ?? true,
                  !source.articles.isEmpty,
                  source.articles.allSatisfy(source.accepts),
                  Set(source.articles.map(\.id)).count == source.articles.count
            else { throw URLError(.cannotParseResponse) }
        }
        return catalog
    }

    enum Order: String, CaseIterable {
        case featured, subscribers, approval, latest
    }

    struct Filter {
        var topic: JournalSource.Topic?
        var kind: JournalSource.Kind?
        var order: Order?
        var followingOnly = false
        var savedOnly = false
        var popularOnly = false
        var query = ""

        private var defaultOrder: Order { followingOnly ? .latest : .featured }

        var activeOrder: Order {
            get { order ?? defaultOrder }
            set { order = newValue == defaultOrder ? nil : newValue }
        }
    }

    func matching(_ filter: Filter, library: JournalLibrary) -> [JournalSource] {
        let terms = BookMap.normalized(filter.query).split(whereSeparator: \.isWhitespace).map(String.init)
        let order = filter.activeOrder
        var results = sources.compactMap { item -> JournalSource? in
            guard filter.topic == nil || item.topic == filter.topic,
                  filter.kind == nil || item.kind == filter.kind,
                  !filter.followingOnly || library.following.contains(item.id) else { return nil }

            var source = item
            if filter.savedOnly {
                source.articles = (library.bookmarks[source.id] ?? []).filter(source.accepts)
            }
            if filter.popularOnly {
                source.articles.removeAll { $0.popularURL == nil }
            }
            if !terms.isEmpty {
                let fields = [source.name, source.author, source.topic.title, source.topic.rawValue,
                              source.kind.title, source.url.host ?? ""]
                let index = BookMap.normalized(fields.joined(separator: " "))
                let remaining = terms.filter { !index.contains($0) }
                source.articles = source.articles.filter { article in
                    let title = BookMap.normalized(article.title)
                    return remaining.allSatisfy { title.contains($0) }
                }
            }
            if order == .latest {
                source.articles.sort { ($0.publishedOn ?? "") > ($1.publishedOn ?? "") }
            }
            return source.articles.isEmpty ? nil : source
        }

        switch order {
        case .featured:
            break
        case .subscribers:
            results.sort { ($0.subscribers ?? -1) > ($1.subscribers ?? -1) }
        case .approval:
            results.sort { ($0.approval ?? -1) > ($1.approval ?? -1) }
        case .latest:
            results.sort { ($0.articles.first?.publishedOn ?? "") > ($1.articles.first?.publishedOn ?? "") }
        }
        return results
    }
}

extension JournalCatalog {
    private static var cacheURL: URL {
        URL.cachesDirectory.appendingPathComponent("journal-v1.json")
    }

    static func local() -> Self {
        let bundle = Bundle.main.url(forResource: "JournalCatalog", withExtension: "json")
        for url in [cacheURL, bundle].compactMap({ $0 }) {
            if let data = try? Data(contentsOf: url), let catalog = try? decode(data) { return catalog }
        }
        return Self(sources: [])
    }

    static func refresh(api: RecommendationAPI = .live) async throws -> Self {
        // One identical request for everyone. Searches, topics and follows stay on the device.
        let data = try await api.data(from: api.site.appendingPathComponent("api/v1/journal"))
        let catalog = try decode(data)
        try Task.checkCancellation()
        try? data.write(to: cacheURL, options: .atomic)
        return catalog
    }
}

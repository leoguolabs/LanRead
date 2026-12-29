import Foundation

/// Interface labels shared with the website.
struct BooklistCopy {
    private static let tables: [String: [String: String]] = {
        var tables = [String: [String: String]]()
        for language in AppLanguage.allCases where language != .system {
            if let url = Bundle.main.url(forResource: language.rawValue, withExtension: "json", subdirectory: "locales"),
               let data = try? Data(contentsOf: url) {
                tables[language.rawValue] = try? JSONDecoder().decode([String: String].self, from: data)
            }
        }
        return tables
    }()

    let language: AppLanguage

    subscript(_ key: String) -> String {
        Self.tables[language.resolved().rawValue]?[key] ?? Self.tables["en"]?[key] ?? key
    }
}

struct BooklistBibliography: Decodable {
    let summary: String?
    let summaryZh: String?
    let summaryHant: String?
    let subtitle: String?
    let publisher: String?
    let editionYear: Int?
    let pages: Int?
    let isbn: String?
    let source: URL?

    func synopsis(in language: AppLanguage) -> String? {
        switch language.resolved() {
        case .zhHans: return summaryZh ?? summary
        case .zhHant: return summaryHant ?? summary ?? summaryZh
        default: return summary ?? summaryZh
        }
    }
}

/// Excerpts and references both contain an HN item ID, author and date. The last
/// field holds the quoted text in excerpts or the reader's stance in references.
struct BooklistPost: Decodable, Identifiable {
    let id: Int
    let author: String
    let date: String
    let content: String

    var url: URL { URL(string: "https://news.ycombinator.com/item?id=\(id)")! }

    init(from decoder: Decoder) throws {
        var row = try decoder.unkeyedContainer()
        id = try row.decode(Int.self)
        author = try row.decode(String.self)
        date = try row.decode(String.self)
        content = try row.decode(String.self)
    }
}

struct BooklistYear: Decodable, Identifiable {
    let year: Int
    let mentions: Int
    let recommended: Int
    let neutral: Int
    let critical: Int
    var id: Int { year }

    init(from decoder: Decoder) throws {
        var row = try decoder.unkeyedContainer()
        year = try row.decode(Int.self)
        mentions = try row.decode(Int.self)
        recommended = try row.decode(Int.self)
        neutral = try row.decode(Int.self)
        critical = try row.decode(Int.self)
    }
}

struct BooklistContext: Decodable {
    let bibliography: BooklistBibliography?
    let years: [BooklistYear]
    let citations: [BooklistPost]
    let related: [String]
}

struct RecommendationBookDetails: Decodable {
    let book: RecommendedBook
    let context: BooklistContext?
    let excerpts: [BooklistPost]
    let sameDiscussion: Bool
    let suggestions: [RecommendedBook]
    let related: [RecommendedBook]
}

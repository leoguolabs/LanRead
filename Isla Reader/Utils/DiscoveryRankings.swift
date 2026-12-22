import Foundation

enum RecommendationPeriod: String, CaseIterable {
    case quarterly, annual

    func countLabel(_ count: Int, copy: BooklistCopy) -> String {
        copy[rawValue + "Count"].replacingOccurrences(of: "{count}", with: count.formatted(.number.locale(copy.language.locale)))
    }
}

struct DiscoveryRankings: Decodable {
    struct Snapshot: Decodable {
        let asOf: TimeInterval
        var books: [RecommendedBook]
        let commentsByBook: [String: [BooklistPost]]

        mutating func prepare(using assets: DiscoveryAssets) {
            // Keep the server's recency order for equal counts, as on the web.
            books = Array(books.filter { ($0.periodCount ?? 0) > 0 }
                .sorted { ($0.periodCount ?? 0) > ($1.periodCount ?? 0) }.prefix(120))
            for index in books.indices {
                books[index].apply(assets)
            }
        }
    }

    var quarterly: Snapshot
    var annual: Snapshot

    subscript(period: RecommendationPeriod) -> Snapshot {
        period == .quarterly ? quarterly : annual
    }
}

struct DiscoveryAssets {
    let guides: [String: [String: String]]
    let covers: Set<String>
}

extension RecommendationAPI {
    func dataset<T: Decodable>(_ file: String, as type: T.Type) async throws -> T {
        let url = site.appendingPathComponent("data/" + file + ".json")
        return try await JSONDecoder().decode(T.self, from: data(from: url))
    }

    func discoveryAssets() async throws -> DiscoveryAssets {
        async let guides = dataset("guides", as: [String: [String: String]].self)
        let covers = try? await dataset("covers", as: [String: [Int]].self)
        return try await DiscoveryAssets(guides: guides, covers: Set((covers ?? [:]).keys))
    }

    func rankings() async throws -> DiscoveryRankings {
        async let manifests = discoveryAssets()
        var rankings = try await dataset("rankings", as: DiscoveryRankings.self)
        let assets = try await manifests
        rankings.quarterly.prepare(using: assets)
        rankings.annual.prepare(using: assets)
        return rankings
    }
}

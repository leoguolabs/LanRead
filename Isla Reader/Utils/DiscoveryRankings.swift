import Foundation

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
}

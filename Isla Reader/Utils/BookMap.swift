import CryptoKit
import Foundation

struct BookMap {
    enum Topic: String, CaseIterable {
        case fiction, humanities, mind, business, science, tech

        init(book: RecommendedBook) {
            // Match the first-topic grouping in Discover's shelf.js.
            switch book.topics.first {
            case "fiction", "science-fiction", "fantasy", "comics", "mystery", "poetry": self = .fiction
            case "psychology", "productivity", "health", "family", "lifestyle", "sports": self = .mind
            case "business", "economics", "startups", "investing": self = .business
            case "math", "physics", "biology", "data-statistics", "space", "climate-energy", "popular-science": self = .science
            case "programming", "systems", "hardware", "ai-ml", "computer-science", "security", "web",
                 "lisp-functional", "software-engineering", "tech-history", "video-games": self = .tech
            default: self = .humanities
            }
        }
    }

    struct Layout: Decodable {
        struct Node: Decodable {
            let id: String
            let point: CGPoint
            let minZoom: CGFloat

            init(id: String, point: CGPoint, minZoom: CGFloat = 1) {
                self.id = id
                self.point = point
                self.minZoom = minZoom
            }

            init(from decoder: Decoder) throws {
                var row = try decoder.unkeyedContainer()
                let id = try row.decode(String.self)
                let x = try row.decode(Double.self)
                let y = try row.decode(Double.self)
                let zoom = try row.decode(CGFloat.self)
                self.init(id: id, point: CGPoint(x: x / 1000, y: y / 1000), minZoom: zoom)
            }
        }

        let version: Int?
        let nodes: [Node]
        let edges: [[Int]]
    }

    struct Star {
        let point: CGPoint
        let minZoom: CGFloat
        let topic: Topic
        let radius: CGFloat
    }

    let books: [RecommendedBook]
    let stars: [Star]
    let neighbors: [[Int]]
    let linkCount: Int
    let indices: [String: Int]
    let isLocal: Bool
    private let searchText: [String]

    init(layout: Layout, catalog: [RecommendedBook], isLocal: Bool = false) throws {
        let byID = Dictionary(catalog.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var ordered = [RecommendedBook]()
        var indices = [String: Int]()
        var stars = [Star]()
        for node in layout.nodes {
            guard let book = byID[node.id], indices[node.id] == nil else { throw URLError(.cannotParseResponse) }
            indices[node.id] = ordered.count
            ordered.append(book)
            stars.append(Star(point: node.point, minZoom: node.minZoom, topic: Topic(book: book),
                              radius: 1.4 + sqrt(CGFloat(book.recommendations)) * 0.18))
        }
        guard layout.version == 2, ordered.count == catalog.count else { throw URLError(.cannotParseResponse) }
        var adjacency = Array(repeating: [Int](), count: ordered.count)
        for edge in layout.edges {
            guard edge.count == 2, edge.allSatisfy(ordered.indices.contains) else { throw URLError(.cannotParseResponse) }
            adjacency[edge[0]].append(edge[1])
            adjacency[edge[1]].append(edge[0])
        }
        self.books = ordered
        self.stars = stars
        self.indices = indices
        self.neighbors = adjacency
        self.linkCount = layout.edges.count
        self.isLocal = isLocal
        searchText = ordered.map { book in
            book.searchText
        }
    }

    static func localMap(for book: RecommendedBook) async throws -> BookMap {
        // Archived works may still be reachable through a detail link.
        let detail = try await RecommendationAPI.live.details(for: book.id)
        let neighbors = detail.sameDiscussion ? detail.suggestions.sorted { $0.recommendations > $1.recommendations } : []
        var nodes = [Layout.Node(id: book.id, point: CGPoint(x: 0.5, y: 0.5))]
        for (index, neighbor) in neighbors.enumerated() {
            let angle = 2 * Double.pi * Double(index) / Double(neighbors.count) - .pi / 2
            nodes.append(Layout.Node(id: neighbor.id, point: CGPoint(x: 0.5 + 0.38 * cos(angle), y: 0.5 + 0.38 * sin(angle))))
        }
        let edges = neighbors.indices.map { [0, $0 + 1] }
        return try BookMap(layout: Layout(version: 2, nodes: nodes, edges: edges), catalog: [book] + neighbors, isLocal: true)
    }

    struct Region {
        let books: [RecommendedBook]
        let linkCount: Int
        let bounds: CGRect
    }

    func region(for topic: Topic) -> Region {
        var bounds = CGRect.null
        var members = [RecommendedBook]()
        var links = 0
        for index in stars.indices where stars[index].topic == topic {
            bounds = bounds.union(CGRect(origin: stars[index].point, size: .zero))
            members.append(books[index])
            for other in neighbors[index] where other > index && stars[other].topic == topic {
                links += 1
            }
        }
        return Region(books: members, linkCount: links, bounds: bounds)
    }

    func related(to id: String) -> [RecommendedBook] {
        guard let index = indices[id] else { return [] }
        return neighbors[index].map { books[$0] }
    }

    static func normalized(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: .current)
    }

    func search(_ query: String) async -> [RecommendedBook] {
        let normalized = Self.normalized(query.trimmingCharacters(in: .whitespacesAndNewlines))
        let terms = normalized.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !terms.isEmpty else { return [] }
        var exact = [RecommendedBook]()
        var partial = [RecommendedBook]()
        for index in books.indices {
            if Task.isCancelled { return [] }
            guard terms.allSatisfy({ searchText[index].contains($0) }) else { continue }
            let book = books[index]
            if Self.normalized(book.title) == normalized
                || Self.normalized(book.zh ?? "") == normalized
                || Self.normalized(book.zhHant ?? "") == normalized {
                exact.append(book)
            } else {
                partial.append(book)
            }
        }
        return exact + partial
    }
}

extension RecommendationAPI {
    private struct MapIndex: Decodable {
        let catalogDigest: String
        let layout: BookMap.Layout
        let books: [RecommendedBook]
    }

    private static let bundledIndex: MapIndex? = {
        guard let file = Bundle.main.url(forResource: "BookMapIndex", withExtension: "json"),
              let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(MapIndex.self, from: data)
    }()

    static var bundledBooks: [RecommendedBook] { bundledIndex?.books ?? [] }

    static func bundledBookMap() async throws -> BookMap? {
        guard let index = bundledIndex else { return nil }
        try Task.checkCancellation()
        return try BookMap(layout: index.layout, catalog: index.books)
    }

    private func currentBundledIndex() async throws -> MapIndex? {
        guard let manifest = try? await data(from: site.appendingPathComponent("data/catalog.json")) else { return nil }
        try Task.checkCancellation()
        let digest = SHA256.hash(data: manifest).map { String(format: "%02x", $0) }.joined()
        guard let index = Self.bundledIndex, digest == index.catalogDigest else { return nil }
        return index
    }

    func searchBooks() async throws -> [RecommendedBook] {
        async let manifests = discoveryAssets()
        var books: [RecommendedBook]
        if let index = try await currentBundledIndex() {
            books = index.books
        } else {
            try Task.checkCancellation()
            books = try await dataset("books", as: [RecommendedBook].self)
        }
        let assets = try await manifests
        for i in books.indices { books[i].apply(assets) }
        return books
    }

    private func mapData() async throws -> (BookMap.Layout, [RecommendedBook]) {
        async let remote = dataset("map", as: BookMap.Layout.self)
        if let index = try await currentBundledIndex() {
            // Prefer live positions and links. Older servers only have the partial overview.
            guard let layout = try? await remote, layout.version == 2 else {
                return (index.layout, index.books)
            }
            if Set(layout.nodes.map(\.id)) == Set(index.books.map(\.id)) {
                return (layout, index.books)
            }
        }
        try Task.checkCancellation()
        return try await (remote, dataset("books", as: [RecommendedBook].self))
    }

    func bookMap() async throws -> BookMap {
        async let manifests = discoveryAssets()
        let (layout, catalog) = try await mapData()
        var books = catalog
        let assets = try await manifests
        try Task.checkCancellation()
        for index in books.indices { books[index].apply(assets) }
        return try BookMap(layout: layout, catalog: books)
    }
}

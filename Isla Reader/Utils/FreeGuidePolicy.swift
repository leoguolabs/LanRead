import Foundation

/// The web reader and the app ship the same list. Membership never depends on a
/// purchase, a remote flag, or the digest of a particular revision.
struct FreeGuidePolicy: Decodable {
    struct Source: Decodable {
        let title: String
        let credit: String
        let sourceURL: URL
        let license: String
        let licenseURL: URL
    }

    struct Notice: Decodable {
        let access: String
        let changes: String
        let shareAlike: String
    }

    let works: [String: Source]
    let messages: [String: Notice]

    static let shared: FreeGuidePolicy? = {
        guard let file = Bundle.main.url(forResource: "free-guides", withExtension: "json",
                                         subdirectory: "locales/policies"),
              let policy = try? JSONDecoder().decode(Self.self, from: Data(contentsOf: file)),
              !policy.works.isEmpty, policy.messages["en"] != nil else {
            DebugLogger.warning("Discover: free guide policy unavailable, disabling ads for published guides")
            return nil
        }
        return policy
    }()

    // Resolve pre-existing offline books before SwiftUI can display the first banner.
    private static let libraryWorks: [UUID: String] = {
        guard let policy = shared else { return [:] }
        var result: [UUID: String] = [:]
        for workID in policy.works.keys {
            for language in policy.messages.keys {
                result[RecommendationCatalog.libraryID(workID: workID, language: language)] = workID
            }
        }
        return result
    }()

    static func workID(for book: Book) -> String? {
        guard book.fileFormat == PublishedReadingGuide.fileFormat else { return nil }
        return libraryWorks[book.id]
    }

    static func isPermanentlyFree(_ book: Book) -> Bool {
        guard book.fileFormat == PublishedReadingGuide.fileFormat else { return false }
        return shared == nil || workID(for: book) != nil
    }

    // The raw download includes a plain-text attribution for legacy clients.
    // Only replace that final block when the linked notice can be shown.
    static func overview(_ summary: String, workID: String?) -> String {
        guard let workID, let source = shared?.works[workID],
              let separator = summary.range(of: "\n\n", options: .backwards),
              summary[separator.upperBound...].contains(source.sourceURL.absoluteString) else {
            return summary
        }
        return String(summary[..<separator.lowerBound])
    }
}

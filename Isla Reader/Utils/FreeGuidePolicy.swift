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

    static let shared = load("free-guides", subdirectory: "locales/policies")

    // The same ad-free works now credit different sources. Match the edition
    // being read rather than relabelling a reader's older offline copy.
    private static let updatedCredits = load("FreeGuideCredits")

    private static func load(_ resource: String, subdirectory: String? = nil) -> Self? {
        guard let file = Bundle.main.url(forResource: resource, withExtension: "json", subdirectory: subdirectory),
              let policy = try? JSONDecoder().decode(Self.self, from: Data(contentsOf: file)),
              !policy.works.isEmpty, policy.messages["en"] != nil else {
            DebugLogger.warning("Discover: unavailable guide policy \(resource)")
            return nil
        }
        return policy
    }

    static func credits(for workID: String, summary: String?) -> Self? {
        guard let shared, let previous = shared.works[workID] else { return nil }
        if let updated = updatedCredits?.works[workID],
           summary == nil || summary?.contains(updated.sourceURL.absoluteString) == true {
            return updatedCredits
        }
        guard let summary else { return shared }
        return summary.contains(previous.sourceURL.absoluteString) ? shared : nil
    }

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
        guard let workID, let source = credits(for: workID, summary: summary)?.works[workID],
              let separator = summary.range(of: "\n\n", options: .backwards),
              summary[separator.upperBound...].contains(source.sourceURL.absoluteString) else {
            return summary
        }
        return String(summary[..<separator.lowerBound])
    }
}

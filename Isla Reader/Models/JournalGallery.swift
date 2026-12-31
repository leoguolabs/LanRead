import Foundation

struct JournalGallery: Decodable {
    enum Topic: String, Decodable, CaseIterable {
        case all, places, people, nature, crafts, history, science

        var title: String {
            NSLocalizedString("journal.gallery.topic." + rawValue, comment: "")
        }
    }

    struct Artwork: Decodable, Identifiable {
        let id: Int
        let accessionNumber: String
        let topics: [Topic]
        let title: String
        let creator: String
        let date: String
        let isPublicDomain: Bool
        let sourceURL: URL
        let previewURL: URL
        let originalURL: URL

        var asset: String { "JournalMet\(id)" }
        var displayTitle: String { NSLocalizedString("journal.gallery.\(id).title", comment: "") }
        var byline: String { NSLocalizedString("journal.gallery.\(id).byline", comment: "") }
        var caption: String { NSLocalizedString("journal.gallery.\(id).caption", comment: "") }

        func matches(_ terms: [Substring], topic: Topic) -> Bool {
            guard topic == .all || topics.contains(topic) else { return false }
            guard !terms.isEmpty else { return true }
            let fields = [title, creator, date, accessionNumber, displayTitle, byline, caption] + topics.map(\.title)
            return terms.allSatisfy { term in
                fields.contains { $0.localizedStandardContains(String(term)) }
            }
        }
    }

    let license: String
    let licenseURL: URL
    let works: [Artwork]

    static let bundled: JournalGallery? = {
        guard let url = Bundle.main.url(forResource: "JournalGallery", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let collection = try? JSONDecoder().decode(Self.self, from: data),
              collection.license == "CC0 1.0",
              collection.licenseURL.absoluteString == "https://creativecommons.org/publicdomain/zero/1.0/",
              !collection.works.isEmpty,
              Set(collection.works.map(\.id)).count == collection.works.count,
              collection.works.allSatisfy({ work in
                  work.isPublicDomain &&
                  work.sourceURL.absoluteString == "https://www.metmuseum.org/art/collection/search/\(work.id)" &&
                  work.previewURL.absoluteString.hasPrefix("https://images.metmuseum.org/CRDImages/") &&
                  work.originalURL.absoluteString.hasPrefix("https://images.metmuseum.org/CRDImages/")
              }) else {
            DebugLogger.warning("Journal gallery is missing or has invalid artwork credits.")
            return nil
        }
        return collection
    }()
}

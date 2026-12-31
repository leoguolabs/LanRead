import Foundation
import Testing
import UIKit
@testable import LanRead

struct JournalGalleryTests {
    @Test
    func galleryShipsWithUniquePublicDomainWorksAndLocalImages() throws {
        let gallery = try #require(JournalGallery.bundled)
        #expect(Set(gallery.works.map(\.id)).count == gallery.works.count)
        #expect(gallery.license == "CC0 1.0")
        #expect(AppSettings.persistedKeys.contains(AppSettings.journalGallerySavedKey))
        for work in gallery.works {
            #expect(work.isPublicDomain)
            #expect(work.sourceURL.host == "www.metmuseum.org")
            #expect(work.previewURL.lastPathComponent == work.originalURL.lastPathComponent)
            #expect(work.originalURL.host == "images.metmuseum.org")
            #expect(UIImage(named: work.asset) != nil)
            for key in ["title", "byline", "caption"] {
                let name = "journal.gallery.\(work.id).\(key)"
                #expect(Bundle.main.localizedString(forKey: name, value: nil, table: nil) != name)
            }
        }
    }

    @Test
    func searchCombinesOriginalArtistAndTitleWithTheSelectedTopic() throws {
        let gallery = try #require(JournalGallery.bundled)
        let terms = "  cezanne  apples ".split(whereSeparator: \.isWhitespace)
        let result = gallery.works.filter { $0.matches(terms, topic: .nature) }
        #expect(result.map(\.id) == [435882])
        #expect(!gallery.works.contains { $0.matches(terms, topic: .people) })
        let birds = try #require(gallery.works.first { $0.id == 451263 })
        #expect(birds.matches(["Mansur"], topic: .nature))
        #expect(birds.matches(["Mansur"], topic: .science))
        #expect(birds.matches([], topic: .all))
    }
}

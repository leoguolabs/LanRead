import Foundation
import Testing
@testable import LanRead

struct JournalTests {
    private func bundled() throws -> JournalCatalog {
        let url = try #require(Bundle.main.url(forResource: "JournalCatalog", withExtension: "json"))
        return try JournalCatalog.decode(Data(contentsOf: url))
    }

    @Test func followsAndBookmarksSurviveRelaunchAndFeedRotation() throws {
        var source = try #require(bundled().sources.first)
        let article = try #require(source.articles.first)
        var library = JournalLibrary()
        library.toggleBookmark(article, in: source.id)
        library.toggleFollow(source.id)
        let data = try JSONEncoder().encode(library)
        var reopened = try JSONDecoder().decode(JournalLibrary.self, from: data)
        source.articles.removeFirst()
        let rotated = JournalCatalog(sources: [source])
        var filter = JournalCatalog.Filter(followingOnly: true, savedOnly: true)
        #expect(rotated.matching(filter, library: reopened).first?.articles == [article])
        var withdrawn = source
        withdrawn.withdrawnURLs = [article.url]
        #expect(JournalCatalog(sources: [withdrawn]).matching(filter, library: reopened).isEmpty)
        reopened.toggleFollow(source.id)
        #expect(rotated.matching(filter, library: reopened).isEmpty)
        filter.followingOnly = false
        #expect(rotated.matching(filter, library: reopened).first?.articles == [article])
        reopened.toggleBookmark(article, in: source.id)
        #expect(rotated.matching(filter, library: reopened).isEmpty)
        #expect(JournalCatalog(sources: []).matching(filter, library: library).isEmpty)
    }

    @Test func subscriberSortingDoesNotMixReadershipAndSubscriptions() throws {
        let catalog = try bundled()
        let ranked = catalog.matching(.init(order: .subscribers), library: JournalLibrary())
        let counts = ranked.compactMap(\.subscribers)
        #expect(!counts.isEmpty)
        #expect(counts.sorted(by: >) == counts)
        #expect(ranked.prefix(counts.count).allSatisfy { $0.subscribers != nil })
        let source = try #require(ranked.first)
        let filter = JournalCatalog.Filter(topic: source.topic, kind: source.kind, query: source.author.uppercased())
        #expect(catalog.matching(filter, library: JournalLibrary()).map(\.id).contains(source.id))
        #expect(catalog.matching(.init(query: "absent-query-312912"), library: JournalLibrary()).isEmpty)
    }

    @Test func followedColumnsShowTheLatestArticlesFirstByDefault() throws {
        let catalog = try bundled()
        let library = JournalLibrary(following: Set(catalog.sources.map(\.id)))
        let following = catalog.matching(.init(followingOnly: true), library: library)
        let dates = following.map { $0.articles.first?.publishedOn ?? "" }
        #expect(dates == dates.sorted(by: >))
        for source in following {
            let dates = source.articles.map { $0.publishedOn ?? "" }
            #expect(dates == dates.sorted(by: >))
        }
    }

    @Test func popularPicksRequirePublisherEvidenceAndKeepSurveysSeparate() throws {
        let catalog = try bundled()
        let picks = catalog.matching(.init(popularOnly: true), library: JournalLibrary())
        #expect(!picks.isEmpty)
        #expect(picks.flatMap(\.articles).allSatisfy { $0.popularURL != nil })
        let publication = try #require(catalog.sources.first { $0.survey != nil })
        #expect(publication.survey?.percentAtLeastEightOutOfTen == 85)
        #expect(publication.approval == nil)
    }

    @Test func approvalOrderExcludesLowSamplesAndInvalidPercentagesFromRanking() throws {
        func source(_ id: String, percent: Double, count: Int) throws -> JournalSource {
            let data = Data("""
                {"id":"\(id)","name":"Sample","author":"Writer","topic":"art","kind":"blog",
                 "url":"https://example.org/","verifiedOn":"2026-01-01","evidenceURL":"https://example.org/survey",
                 "ratingCount":\(count),"ratingPercent":\(percent),
                 "articles":[{"title":"Sample","url":"https://example.org/\(id)"}]}
                """.utf8)
            return try JSONDecoder().decode(JournalSource.self, from: data)
        }
        let catalog = JournalCatalog(sources: [
            try source("small", percent: 100, count: 99),
            try source("first", percent: 87, count: 100),
            try source("invalid", percent: 101, count: 800),
            try source("second", percent: 95, count: 300)
        ])
        let ranked = catalog.matching(.init(order: .approval), library: JournalLibrary())
        #expect(ranked.prefix(2).map(\.id) == ["second", "first"])
        #expect(ranked.dropFirst(2).allSatisfy { $0.approval == nil })
    }

    @Test func malformedAndOffsiteCatalogsAreRejected() throws {
        let url = try #require(Bundle.main.url(forResource: "JournalCatalog", withExtension: "json"))
        let data = try Data(contentsOf: url)
        let source = try #require(JournalCatalog.decode(data).sources.first)
        let first = try #require(source.articles.first)
        for unsafe in ["javascript:alert(1)", "https://example.test/", "https://name@\(source.url.host ?? "")/"] {
            let raw = String(decoding: data, as: UTF8.self).replacingOccurrences(of: first.url.absoluteString, with: unsafe)
            #expect(throws: (any Error).self) { try JournalCatalog.decode(Data(raw.utf8)) }
        }
        #expect(throws: (any Error).self) { try JournalCatalog.decode(Data("{}".utf8)) }
    }
}

import CoreData
import Foundation
import Testing
@testable import LanRead

struct ReadingRecallTests {
    @Test
    func dailySelectionSurvivesRelaunchAndRespectsFeedbackAcrossDaylightSaving() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/New_York"))
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 8, hour: 8)))
        let tomorrow = try #require(calendar.date(byAdding: .day, value: 1, to: today))
        let book = UUID()
        let items = (1...5).map { index in
            DailyHighlightReview.Candidate(id: UUID(), book: index == 1 ? UUID() : book,
                                           createdAt: today.addingTimeInterval(Double(-index * 86_400)))
        }
        var review = DailyHighlightReview()
        review.refresh(items, now: today, calendar: calendar)
        #expect(review.ids.count == 3)
        #expect(review.current == items.last?.id)
        #expect(review.ids.contains(items[0].id))
        let original = review.ids
        let revisit = try #require(review.current)
        review.respond(revisit: true, calendar: calendar)
        review.advance()
        let expected = review.current
        let saved = try JSONEncoder().encode(review)
        var reopened = try JSONDecoder().decode(DailyHighlightReview.self, from: saved)
        reopened.refresh(items.reversed(), now: today, calendar: calendar)
        #expect(reopened.ids == original)
        #expect(reopened.current == expected)
        reopened.respond(revisit: false, calendar: calendar)
        reopened.respond(revisit: false, calendar: calendar)
        #expect(reopened.finished)
        reopened.refresh(items, now: tomorrow, calendar: calendar)
        #expect(reopened.current == revisit)
        #expect(Set(original).intersection(reopened.ids) == [revisit])
    }

    @Test
    func reviewDropsDeletedQuotesAndNeverRepeatsASingleCardWithinTheWeek() throws {
        let today = Date()
        let later = try #require(Calendar.current.date(byAdding: .day, value: 7, to: today))
        let item = DailyHighlightReview.Candidate(id: UUID(), book: UUID(), createdAt: today)
        var review = DailyHighlightReview()
        review.refresh([item], now: today)
        review.advance()
        #expect(review.current == item.id)
        review.respond(revisit: false)
        review.refresh([item], now: today.addingTimeInterval(2 * 86_400))
        #expect(review.ids.isEmpty)
        review.refresh([item], now: later)
        #expect(review.current == item.id)
        review.refresh([], now: later)
        #expect(review.ids.isEmpty)
        #expect(review.current == nil)
    }

    @Test
    func aRepeatedQuoteDoesNotBorrowContextFromTheWrongOccurrence() async {
        let chapter = #"[{"title":"One","content":"First. Tea. Next. Tea. Last.","order":"0"}]"#
        let ambiguous = await ReadingPassageView.contextAround("Tea.", chapterIndex: 0, metadata: chapter)
        #expect(ambiguous == nil)
        let unique = await ReadingPassageView.contextAround("Next.", chapterIndex: 0, metadata: chapter)
        #expect(unique?.before == "First. Tea.")
        #expect(unique?.after == "Tea. Last.")
    }
}

extension ReadingRecallTests {
    @Test @MainActor
    func searchAndRelatedHighlightsHonorBookScopeAndNeverWriteProgress() async throws {
        let store = PersistenceController(inMemory: true)
        let context = store.container.viewContext
        func insert(_ title: String, quote: String) throws -> Book {
            let metadata = EPubMetadata(title: title, author: nil, language: "en", coverImageData: nil,
                                        chapters: [], tocItems: [], totalPages: 1, resourcesBaseURL: nil)
            let chapter = #"[{"title":"One","order":"0","content":"A telescope behind the curtain."}]"#
            return try BookImportService.insertBook(
                metadata: metadata, chapterJSON: chapter, fileName: title + ".epub", fileSize: 10,
                checksum: UUID().uuidString, context: context
            ) { book in
                let mark = Highlight(context: context)
                mark.book = book
                mark.id = UUID()
                mark.selectedText = quote
                mark.note = "Café at dawn. 蓝色书签，观察记录。注意力。"
                mark.startPosition = #"{"chapterIndex":0,"pageIndex":0}"#
                mark.endPosition = mark.startPosition
                mark.pageNumber = 1
                mark.colorHex = "FFFF00"
                mark.createdAt = Date()
                mark.updatedAt = Date()
                book.aiSummary = "A rainstorm in June."
                book.aiSummaryGeneratedAt = Date()
            }
        }
        let current = try insert("Current", quote: "Attention matters.")
        let other = try insert("Other", quote: "Pay attention to the sky.")
        let restricted = try insert("Hidden", quote: "Attention to details.")
        restricted.fileFormat = PublishedReadingGuide.fileFormat
        restricted.id = RecommendationCatalog.libraryID(workID: "OL21221785W", language: "en")
        try context.save()
        let coordinator = store.container.persistentStoreCoordinator
        let originalPosition = other.readingProgress?.currentPosition
        let shelf = [other.objectID, restricted.objectID]
        func search(_ term: String, body: Bool = false) async throws -> LocalReadingSearch.Results {
            try await LocalReadingSearch.search(term, books: shelf, language: .en, includeBody: body, coordinator: coordinator)
        }

        let notes = try await search("CAFE")
        #expect(notes.notes.map(\.bookTitle) == ["Other"])
        let guides = try await search("rainstorm")
        #expect(guides.guides.map(\.bookTitle) == ["Other"])
        let quick = try await search("telescope")
        #expect(quick.isEmpty)
        let full = try await search("telescope", body: true)
        #expect(full.chapters.map(\.bookTitle) == ["Other"])
        let marks = try await search("attention")
        #expect(marks.highlights.map(\.bookTitle) == ["Other"])

        let index = try await RelatedHighlightIndex.load(excluding: current.objectID, language: .en, coordinator: coordinator)
        let matches = await index.matches(for: "An exercise in attention.")
        #expect(matches.map(\.passage.bookTitle) == ["Other"])
        let unrelated = await index.matches(for: "A rocket flies beyond the lunar orbit.")
        #expect(unrelated.isEmpty)
        let weak = await index.matches(for: "A different dawn")
        #expect(weak.isEmpty)
        let incidental = await index.matches(for: "他在观察一辆蓝色的列车。")
        #expect(incidental.isEmpty)
        let keywordInNote = await index.matches(for: "把注意力放在一片叶子上。")
        #expect(keywordInNote.map(\.passage.bookTitle) == ["Other"])
        #expect(other.readingProgress?.currentPosition == originalPosition)
        #expect(!context.hasChanges)
    }
}

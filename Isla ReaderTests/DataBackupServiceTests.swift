import CoreData
import Foundation
import Testing
@testable import LanRead

struct DataBackupServiceTests {
    @Test @MainActor
    func combinedBackupsRestoreHighlightsAndAnnotationsWithoutDuplicates() async throws {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.container.viewContext
        let now = Date()
        let book = Book(context: context)
        book.id = UUID()
        book.title = "Backup fixture"
        book.filePath = "book.epub"
        book.fileFormat = "epub"
        book.fileSize = 10
        book.checksum = UUID().uuidString
        book.totalPages = 5
        book.createdAt = now
        book.updatedAt = now

        let highlight = Highlight(context: context)
        let highlightID = UUID()
        highlight.id = highlightID
        highlight.selectedText = "Highlighted sentence"
        highlight.note = "Reader's note"
        highlight.startPosition = "{\"offset\":3}"
        highlight.endPosition = "{\"offset\":12}"
        highlight.chapter = "One"
        highlight.pageNumber = 2
        highlight.colorHex = "FFDD00"
        highlight.createdAt = now
        highlight.updatedAt = now
        highlight.book = book

        let annotation = Annotation(context: context)
        let annotationID = UUID()
        annotation.id = annotationID
        annotation.content = "Margin note"
        annotation.position = "{\"offset\":7}"
        annotation.associatedText = "Source text"
        annotation.pageNumber = 3
        annotation.createdAt = now
        annotation.updatedAt = now
        annotation.book = book
        try context.save()

        let service = DataBackupService.shared
        SkimmingModeService.shared.storeLastVisitedChapterIndex(3, for: book)
        defer { SkimmingModeService.shared.clearStoredProgress(for: [book.id]) }
        let backup = try await service.exportAllDataExceptBooks(context: context)
        defer { try? FileManager.default.removeItem(at: backup) }
        SkimmingModeService.shared.clearStoredProgress(for: [book.id])
        context.delete(highlight)
        context.delete(annotation)
        try context.save()

        for _ in 0..<2 {
            let result = try await service.importReadingData(from: backup, context: context)
            #expect(result.matchedBooks == 1)
            #expect(SkimmingModeService.shared.lastVisitedChapterIndex(for: book) == 3)
            #expect(result.updatedHighlights == 1)
            #expect(result.updatedAnnotations == 1)
            let highlights = try context.fetch(Highlight.fetchRequest())
            let annotations = try context.fetch(Annotation.fetchRequest())
            #expect(highlights.count == 1)
            #expect(annotations.count == 1)
            let restoredHighlight = try #require(highlights.first)
            #expect(restoredHighlight.id == highlightID)
            #expect(restoredHighlight.note == "Reader's note")
            #expect(restoredHighlight.startPosition == "{\"offset\":3}")
            #expect(restoredHighlight.colorHex == "FFDD00")
            #expect(restoredHighlight.book == book)
            let restoredAnnotation = try #require(annotations.first)
            #expect(restoredAnnotation.id == annotationID)
            #expect(restoredAnnotation.content == "Margin note")
            #expect(restoredAnnotation.associatedText == "Source text")
            #expect(restoredAnnotation.book == book)
        }

        let combined = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: backup)) as? [String: Any])
        var legacy = try #require(combined["readingData"] as? [String: Any])
        var legacyBooks = try #require(legacy["books"] as? [[String: Any]])
        for index in legacyBooks.indices {
            legacyBooks[index].removeValue(forKey: "lastVisitedSkimmingChapter")
        }
        legacy["books"] = legacyBooks
        let legacyURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: legacyURL) }
        try JSONSerialization.data(withJSONObject: legacy).write(to: legacyURL)
        let legacyResult = try await service.importReadingData(from: legacyURL, context: context)
        #expect(legacyResult.matchedBooks == 1)
        #expect(legacyResult.updatedHighlights == 0)
        #expect(legacyResult.updatedAnnotations == 0)
        #expect(try context.count(for: Highlight.fetchRequest()) == 1)
        #expect(try context.count(for: Annotation.fetchRequest()) == 1)
    }
}

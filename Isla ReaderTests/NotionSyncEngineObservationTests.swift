//
//  NotionSyncEngineObservationTests.swift
//  LanReadTests
//

import CoreData
import Foundation
import Testing
@testable import LanRead

struct NotionSyncEngineObservationTests {
    @Test
    @MainActor
    func savingASecondHighlightAppendsOnlyThatHighlightThroughThePersistentQueue() async throws {
        let persistence = PersistenceController(inMemory: true)
        let container = persistence.container
        let context = container.viewContext
        let queue = CoreDataSyncQueueStore(container: container)
        let engine = NotionSyncEngine(container: container, queueStore: queue, networkMonitor: NetworkMonitor())
        engine.observeCoreDataChanges()
        defer { withExtendedLifetime(engine) {} }
        let api = InMemoryNotionPageAPI()
        let disk = NotionPageSyncStateStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        defer { try? disk.clear() }
        let processor = NotionSyncQueueProcessor(
            queueStore: queue,
            bookSyncer: FixtureBookSyncer(),
            blockAppender: NotionPageBlockAppender(
                notionClient: api,
                snapshotStore: CoreDataNotionHighlightSnapshotStore(container: container),
                stateStore: disk,
                highlightSortModeProvider: { .chapter }
            ),
            syncConfigStore: CoreDataNotionSyncConfigStore(container: container)
        )
        let fixture = makeBookFixture(context: context, title: "Append test")
        try context.save()
        await processor.setNotionReady(true)
        let before = await api.blocks
        #expect(before.filter { $0["type"] == .string("quote") }.count == 1)

        let second = Highlight(context: context)
        second.id = UUID()
        second.selectedText = "Another passage"
        second.startPosition = fixture.highlight.startPosition
        second.endPosition = fixture.highlight.endPosition
        second.chapter = fixture.highlight.chapter
        second.pageNumber = fixture.highlight.pageNumber
        second.createdAt = Date()
        second.updatedAt = second.createdAt
        second.colorHex = "FFFF00"
        second.book = fixture.book
        try context.save()
        await processor.triggerSyncNow(reason: "test_second_save")
        let after = await api.blocks
        #expect(Array(after.prefix(before.count)) == before)
        #expect(after.dropFirst(before.count).map(NotionPageSyncState.text(of:)) == ["", "Another passage"])
        #expect(await api.appends.count == 2)
        #expect(await api.archives.isEmpty)
        #expect(await api.updates.isEmpty)
        #expect(try context.count(for: SyncQueueItem.fetchRequest()) == 0)
    }

    @Test
    @MainActor
    func deletingSingleHighlightKeepsBookMetadataAvailable() throws {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.container.viewContext
        let engine = makeEngine(container: persistence.container)

        let fixture = makeBookFixture(context: context, title: "Keep Book")
        try context.save()

        context.delete(fixture.highlight)

        let touchedBooks = engine.collectTouchedBookInfo(in: context)

        #expect(touchedBooks.count == 1)
        let touched = try #require(touchedBooks[fixture.book.id.uuidString])
        #expect(touched.changes.count == 1)
        #expect(touched.changes.first?.id == fixture.highlight.id)
        #expect(touched.changes.first?.deleted == true)
        #expect(touched.changes.first?.previousQuoteHash == NotionPageSyncState.exportedTextHash("Highlight"))
        #expect(touched.metadata == NotionSyncBookMetadata(
            id: fixture.book.id.uuidString,
            title: "Keep Book",
            author: "Author",
            statusRaw: ReadingStatus.reading.rawValue,
            progressPercentage: 0.42
        ))
    }

    @Test
    @MainActor
    func deletingBookSkipsDeletedHighlightSyncMetadata() throws {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.container.viewContext
        let engine = makeEngine(container: persistence.container)

        let fixture = makeBookFixture(context: context, title: "Remove Book")
        try context.save()

        context.delete(fixture.highlight)
        context.delete(fixture.libraryItem)
        context.delete(fixture.book)

        let touchedBooks = engine.collectTouchedBookInfo(in: context)

        #expect(touchedBooks.isEmpty)
    }
}

private extension NotionSyncEngineObservationTests {
    struct BookFixture {
        let book: Book
        let libraryItem: LibraryItem
        let highlight: Highlight
    }

    func makeEngine(container: NSPersistentContainer) -> NotionSyncEngine {
        NotionSyncEngine(
            container: container,
            queueStore: CoreDataSyncQueueStore(container: container),
            networkMonitor: NetworkMonitor(),
            notificationCenter: NotificationCenter()
        )
    }

    func makeBookFixture(context: NSManagedObjectContext, title: String) -> BookFixture {
        let now = Date()

        let book = Book(context: context)
        book.id = UUID()
        book.title = title
        book.author = "Author"
        book.language = "en"
        book.filePath = UUID().uuidString + ".epub"
        book.fileFormat = "epub"
        book.fileSize = 123
        book.checksum = UUID().uuidString
        book.totalPages = 100
        book.createdAt = now
        book.updatedAt = now

        let libraryItem = LibraryItem(context: context)
        libraryItem.id = UUID()
        libraryItem.status = .reading
        libraryItem.isFavorite = false
        libraryItem.rating = 0
        libraryItem.addedAt = now
        libraryItem.lastAccessedAt = now
        libraryItem.sortOrder = 1
        libraryItem.book = book

        let readingProgress = ReadingProgress(context: context)
        readingProgress.id = UUID()
        readingProgress.currentPage = 1
        readingProgress.currentChapter = "Chapter 1"
        readingProgress.currentPosition = "{\"chapterIndex\":0,\"pageIndex\":0}"
        readingProgress.progressPercentage = 0.42
        readingProgress.lastReadAt = now
        readingProgress.totalReadingTime = 60
        readingProgress.createdAt = now
        readingProgress.updatedAt = now
        readingProgress.book = book

        let highlight = Highlight(context: context)
        highlight.id = UUID()
        highlight.selectedText = "Highlight"
        highlight.startPosition = "{\"chapterIndex\":0,\"pageIndex\":0}"
        highlight.endPosition = "{\"chapterIndex\":0,\"pageIndex\":1}"
        highlight.chapter = "Chapter 1"
        highlight.pageNumber = 0
        highlight.colorHex = "FFFF00"
        highlight.note = "Note"
        highlight.createdAt = now
        highlight.updatedAt = now
        highlight.book = book

        return BookFixture(book: book, libraryItem: libraryItem, highlight: highlight)
    }
}

private actor FixtureBookSyncer: NotionBookSyncing {
    func sync(book: BookInfo) async throws -> String { "page" }
}

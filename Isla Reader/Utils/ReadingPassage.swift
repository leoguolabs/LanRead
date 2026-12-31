import CoreData
import Foundation

/// A value snapshot. Only object IDs cross the boundary between the search context and SwiftUI.
struct ReadingPassage: Identifiable, Sendable {
    enum Source: Hashable, Sendable {
        case highlight(NSManagedObjectID)
        case annotation(NSManagedObjectID)
        case overview
        case guide(Int)
        case body(Int)
    }

    struct ID: Hashable, Sendable {
        let book: NSManagedObjectID
        let source: Source
    }

    let id: ID
    let bookTitle: String
    let chapter: String?
    let quote: String
    let note: String?
    let date: Date?

    init(book: Book, language: AppLanguage, source: Source, chapter: String? = nil, quote: String, note: String? = nil, date: Date? = nil) {
        id = ID(book: book.objectID, source: source)
        bookTitle = book.displayTitle(in: language)
        self.chapter = chapter
        self.quote = quote
        self.note = note
        self.date = date
    }

    init(_ highlight: Highlight, language: AppLanguage) {
        self.init(book: highlight.book, language: language, source: .highlight(highlight.objectID), chapter: highlight.chapter,
                  quote: highlight.selectedText, note: highlight.note, date: highlight.createdAt)
    }

    func book(in context: NSManagedObjectContext) -> Book? {
        guard let book = try? context.existingObject(with: id.book) as? Book,
              !book.isDeleted, book.libraryItem != nil, !GuideRestrictions.isHidden(book) else { return nil }
        return book
    }

    func highlight(in context: NSManagedObjectContext) -> Highlight? {
        guard case .highlight(let objectID) = id.source,
              let highlight = try? context.existingObject(with: objectID) as? Highlight,
              !highlight.isDeleted, highlight.book.objectID == id.book else { return nil }
        return highlight
    }

    func readingLocation(in context: NSManagedObjectContext) -> BookmarkLocation? {
        if case .annotation(let objectID) = id.source {
            guard let annotation = try? context.existingObject(with: objectID) as? Annotation,
                  !annotation.isDeleted, annotation.book.objectID == id.book,
                  let anchor = try? JSONDecoder().decode(ReadingSelectionAnchor.self, from: Data(annotation.position.utf8)),
                  anchor.chapterIndex >= 0, anchor.pageIndex >= 0 else { return nil }
            return anchor.location(chapter: annotation.chapter)
        }
        return highlight(in: context)?.readingLocation
    }

    static let matchOptions: String.CompareOptions = [.caseInsensitive, .widthInsensitive, .diacriticInsensitive]

    static func contains(_ text: String?, _ term: String) -> Bool {
        text?.range(of: term, options: matchOptions) != nil
    }

    /// Center the snippet on the match so a hit near the end of a long note is still visible.
    static func excerpt(_ text: String, around term: String, radius: Int = 22) -> String {
        guard !term.isEmpty, let match = text.range(of: term, options: matchOptions) else { return text }
        let start = text.index(match.lowerBound, offsetBy: -radius, limitedBy: text.startIndex) ?? text.startIndex
        let end = text.index(match.upperBound, offsetBy: radius, limitedBy: text.endIndex) ?? text.endIndex
        return (start == text.startIndex ? "" : "…") + text[start..<end] + (end == text.endIndex ? "" : "…")
    }
}

enum LocalReadingSearch {
    struct Results {
        var highlights: [ReadingPassage] = []
        var notes: [ReadingPassage] = []
        var guides: [ReadingPassage] = []
        var chapters: [ReadingPassage] = []

        var isEmpty: Bool {
            highlights.isEmpty && notes.isEmpty && guides.isEmpty && chapters.isEmpty
        }
    }

    /// Use the same visible, filtered shelf as the title grid. Fault each book back out
    /// after searching it, especially when scanning large EPUB chapter payloads.
    static func search(
        _ term: String,
        books: [NSManagedObjectID],
        language: AppLanguage,
        includeBody: Bool,
        coordinator: NSPersistentStoreCoordinator
    ) async throws -> Results {
        var results = Results()
        guard !term.isEmpty, !books.isEmpty else { return results }
        let context = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        context.persistentStoreCoordinator = coordinator
        for id in books {
            try Task.checkCancellation()
            let matches = try await context.perform {
                defer { context.reset() }
                guard let book = try context.existingObject(with: id) as? Book, book.libraryItem != nil,
                      !GuideRestrictions.isHidden(book) else { return Results() }
                return autoreleasepool {
                    Self.matches(in: book, term: term, language: language, includeBody: includeBody)
                }
            }
            results.highlights += matches.highlights
            results.notes += matches.notes
            results.guides += matches.guides
            results.chapters += matches.chapters
        }
        return results
    }

    private static func matches(in book: Book, term: String, language: AppLanguage, includeBody: Bool) -> Results {
        var results = Results()
        let highlights = (book.highlights as? Set<Highlight> ?? []).sorted { $0.createdAt > $1.createdAt }
        for highlight in highlights {
            if ReadingPassage.contains(highlight.selectedText, term) {
                results.highlights.append(ReadingPassage(highlight, language: language))
            } else if ReadingPassage.contains(highlight.note, term) {
                results.notes.append(ReadingPassage(highlight, language: language))
            }
        }
        let annotations = (book.annotations as? Set<Annotation> ?? []).sorted { $0.createdAt > $1.createdAt }
        for annotation in annotations where ReadingPassage.contains(annotation.content, term)
            || ReadingPassage.contains(annotation.associatedText, term) {
            results.notes.append(ReadingPassage(book: book, language: language, source: .annotation(annotation.objectID),
                                                chapter: annotation.chapter, quote: annotation.associatedText ?? "",
                                                note: annotation.content, date: annotation.createdAt))
        }

        if let guide = AISummaryService.shared.cachedSummary(for: book, includingOutdated: true, language: language) {
            let content = ([guide.summary] + guide.keyPoints).joined(separator: "\n\n")
            if ReadingPassage.contains(content, term) {
                results.guides.append(ReadingPassage(book: book, language: language, source: .overview, quote: content))
            }
        }

        if let json = book.skimmingSummaries,
           let summaries = try? JSONDecoder().decode([String: SkimmingChapterSummary].self, from: Data(json.utf8)) {
            let isGuide = book.fileFormat == PublishedReadingGuide.fileFormat
            var chapters: [(Int, SkimmingChapterSummary)] = []
            for (key, chapter) in summaries {
                if isGuide, let order = Int(key), order >= 0 {
                    chapters.append((order, chapter))
                } else if !isGuide, key.hasPrefix(book.id.uuidString + "-"),
                          let order = Int(key.dropFirst(book.id.uuidString.count + 1).prefix(while: \.isNumber)),
                          key == SkimmingModeService.cacheKey(bookID: book.id, chapterOrder: order, language: language) {
                    chapters.append((order, chapter))
                }
            }
            let copy = BooklistCopy(language: language)
            for (order, chapter) in chapters.sorted(by: { $0.0 < $1.0 }) {
                let text = PublishedReadingGuide.chapterContent(chapter, copy: copy).paragraphs.joined(separator: "\n\n")
                if ReadingPassage.contains(chapter.chapterTitle, term) || ReadingPassage.contains(text, term) {
                    results.guides.append(ReadingPassage(book: book, language: language, source: .guide(order),
                                                         chapter: chapter.chapterTitle, quote: text))
                }
            }
        }

        // Published guides already appear above. They are never presented as the original book.
        if includeBody, book.fileFormat != PublishedReadingGuide.fileFormat {
            for chapter in (try? SkimmingModeService.storedChapters(book.metadata)) ?? [] where chapter.order >= 0 {
                guard ReadingPassage.contains(chapter.content, term) else { continue }
                results.chapters.append(ReadingPassage(book: book, language: language, source: .body(chapter.order), chapter: chapter.title,
                                                       quote: ReadingPassage.excerpt(chapter.content, around: term, radius: 100)))
            }
        }
        return results
    }
}

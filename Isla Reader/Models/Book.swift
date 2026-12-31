//
//  Book.swift
//  LanRead
//
//  Created by 郭亮 on 2025/9/10.
//

import Foundation
import CoreData
import SwiftUI

@objc(Book)
public class Book: NSManagedObject {
    
}

extension Book {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Book> {
        return NSFetchRequest<Book>(entityName: "Book")
    }
    
    @NSManaged public var id: UUID
    @NSManaged public var title: String
    @NSManaged public var author: String?
    @NSManaged public var language: String?
    @NSManaged public var coverImageData: Data?
    @NSManaged public var filePath: String
    @NSManaged public var fileFormat: String // epub, txt, etc.
    @NSManaged public var fileSize: Int64
    @NSManaged public var checksum: String
    @NSManaged public var totalPages: Int32
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var metadata: String? // JSON string for additional metadata
    @NSManaged public var aiSummary: String?
    @NSManaged public var aiKeyPoints: String? // Versioned guide metadata (legacy stores contain a key points array)
    @NSManaged public var aiSummaryGeneratedAt: Date?
    @NSManaged public var skimmingSummaries: String? // JSON string for skimming mode summaries
    @NSManaged public var notionPageId: String?
    
    // Relationships
    @NSManaged public var readingProgress: ReadingProgress?
    @NSManaged public var bookmarks: NSSet?
    @NSManaged public var highlights: NSSet?
    @NSManaged public var annotations: NSSet?
    @NSManaged public var libraryItem: LibraryItem?
    
}

// MARK: Generated accessors for highlights
extension Book {
    
    @objc(addHighlightsObject:)
    @NSManaged public func addToHighlights(_ value: Highlight)
    
    @objc(removeHighlightsObject:)
    @NSManaged public func removeFromHighlights(_ value: Highlight)
    
    @objc(addHighlights:)
    @NSManaged public func addToHighlights(_ values: NSSet)
    
    @objc(removeHighlights:)
    @NSManaged public func removeFromHighlights(_ values: NSSet)
    
}

// MARK: Generated accessors for bookmarks
extension Book {
    
    @objc(addBookmarksObject:)
    @NSManaged public func addToBookmarks(_ value: Bookmark)
    
    @objc(removeBookmarksObject:)
    @NSManaged public func removeFromBookmarks(_ value: Bookmark)
    
    @objc(addBookmarks:)
    @NSManaged public func addToBookmarks(_ values: NSSet)
    
    @objc(removeBookmarks:)
    @NSManaged public func removeFromBookmarks(_ values: NSSet)
    
}

// MARK: Generated accessors for annotations
extension Book {
    
    @objc(addAnnotationsObject:)
    @NSManaged public func addToAnnotations(_ value: Annotation)
    
    @objc(removeAnnotationsObject:)
    @NSManaged public func removeFromAnnotations(_ value: Annotation)
    
    @objc(addAnnotations:)
    @NSManaged public func addToAnnotations(_ values: NSSet)
    
    @objc(removeAnnotations:)
    @NSManaged public func removeFromAnnotations(_ values: NSSet)
    
}

extension Book: Identifiable {
    
    var coverImage: Image? {
        guard let coverImageData = coverImageData,
              let uiImage = UIImage(data: coverImageData) else {
            return nil
        }
        return Image(uiImage: uiImage)
    }
    
    var displayTitle: String {
        displayTitle(in: AppSettings.shared.language)
    }

    func displayTitle(in language: AppLanguage) -> String {
        if title.isEmpty { return NSLocalizedString("book.info.unknown_title", comment: "") }
        if fileFormat == PublishedReadingGuide.fileFormat {
            return PublishedReadingGuide.displayTitle(title, in: language)
        }
        return title
    }
    
    var displayAuthor: String {
        guard let author, !author.isEmpty else {
            return NSLocalizedString("book.info.unknown_author", comment: "")
        }
        return author
    }
    
    var formattedFileSize: String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useKB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: fileSize)
    }
    
    var sortedBookmarks: [Bookmark] {
        guard let bookmarks = bookmarks as? Set<Bookmark> else { return [] }
        return bookmarks.sorted { $0.createdAt > $1.createdAt }
    }
    
}

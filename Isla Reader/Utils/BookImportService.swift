//
//  BookImportService.swift
//  LanRead
//
//  Created by AI Assistant on 2025/1/20.
//

import Foundation
import CoreData
import CryptoKit

final class BookImportService: ObservableObject {
    static let shared = BookImportService()
    
    @Published var isImporting = false
    @Published var importProgress: Double = 0.0
    @Published var importError: String?
    
    private init() {}
    
    func importBook(from url: URL, context: NSManagedObjectContext) async throws -> Book {
        DebugLogger.info("BookImportService: 开始导入书籍")
        DebugLogger.info("BookImportService: 文件URL: \(url.absoluteString)")
        
        await MainActor.run {
            isImporting = true
            importProgress = 0.0
            importError = nil
        }
        
        defer {
            Task { @MainActor in
                isImporting = false
                importProgress = 0.0
            }
        }
        
        do {
            // 1. 检查文件格式
            DebugLogger.info("BookImportService: 步骤1 - 检查文件格式")
            await updateProgress(0.1)
            let fileExtension = url.pathExtension.lowercased()
            DebugLogger.info("BookImportService: 文件扩展名: \(fileExtension)")
            guard fileExtension == "epub" else {
                DebugLogger.error("BookImportService: 不支持的文件格式: \(fileExtension)")
                throw BookImportError.unsupportedFormat
            }
            
            // 2. 计算文件校验和
            DebugLogger.info("BookImportService: 步骤2 - 计算文件校验和")
            await updateProgress(0.2)
            let fileData = try Data(contentsOf: url)
            DebugLogger.info("BookImportService: 文件大小: \(fileData.count) bytes")
            let checksum = SHA256.hash(data: fileData).compactMap { String(format: "%02x", $0) }.joined()
            DebugLogger.info("BookImportService: 文件校验和: \(checksum)")
            
            // 3. 检查是否已导入
            DebugLogger.info("BookImportService: 步骤3 - 检查是否已导入")
            await updateProgress(0.3)
            try await context.perform {
                try Self.checkForDuplicate(checksum: checksum, context: context)
            }
            DebugLogger.info("BookImportService: 书籍未重复，可以导入")
            
            // 4. 解析ePub文件
            DebugLogger.info("BookImportService: 步骤4 - 解析ePub文件")
            await updateProgress(0.4)
            let metadata = try EPubParser.parseEPub(from: url)
            DebugLogger.info("BookImportService: 解析成功 - 标题: \(metadata.title), 作者: \(metadata.author ?? "未知")")
            DebugLogger.info("BookImportService: 章节数量: \(metadata.chapters.count), 总页数: \(metadata.totalPages)")
            
            let chaptersData = try JSONEncoder().encode(metadata.chapters.map { chapter in
                [
                    "title": chapter.title,
                    "content": chapter.content,
                    "order": String(chapter.order)
                ]
            })
            let chapterJSON = String(decoding: chaptersData, as: UTF8.self)

            // 5. 创建应用文档目录中的存储路径
            DebugLogger.info("BookImportService: 步骤5 - 创建存储路径")
            await updateProgress(0.6)
            guard let booksDirectory = BookFileLocator.booksDirectory() else {
                DebugLogger.error("BookImportService: 无法解析书籍目录")
                throw BookImportError.saveError(NSLocalizedString("library.import.error.directory", comment: ""))
            }
            DebugLogger.info("BookImportService: 书籍目录: \(booksDirectory.path)")
            try FileManager.default.createDirectory(at: booksDirectory, withIntermediateDirectories: true)
            
            let bookFileName = "\(UUID().uuidString).epub"
            let destinationURL = booksDirectory.appendingPathComponent(bookFileName)
            DebugLogger.info("BookImportService: 目标文件路径: \(destinationURL.path)")
            try FileManager.default.copyItem(at: url, to: destinationURL)
            DebugLogger.success("BookImportService: 文件复制成功")
            DebugLogger.info("BookImportService: 存储相对路径: \(bookFileName)")
            
            await updateProgress(0.8)
            let book: Book
            do {
                book = try await context.perform {
                    try Self.checkForDuplicate(checksum: checksum, context: context)
                    return try Self.insertBook(
                        metadata: metadata,
                        chapterJSON: chapterJSON,
                        fileName: bookFileName,
                        fileSize: Int64(fileData.count),
                        checksum: checksum,
                        context: context
                    )
                }
            } catch {
                try? FileManager.default.removeItem(at: destinationURL)
                throw error
            }
            await updateProgress(1.0)
            DebugLogger.success("BookImportService: 书籍导入完成: \(metadata.title)")
            return book
        } catch {
            let userMessage = BookImportError.message(for: error)
            DebugLogger.error("BookImportService: 导入失败: \(userMessage)")
            DebugLogger.error("BookImportService: 错误详情: \(error)")
            await MainActor.run {
                importError = userMessage
            }
            throw error
        }
    }
    
    static func insertBook(
        metadata: EPubMetadata,
        chapterJSON: String,
        fileName: String,
        fileSize: Int64,
        checksum: String,
        context: NSManagedObjectContext,
        configure: (Book) -> Void = { _ in }
    ) throws -> Book {
        let book = Book(context: context)
        book.id = UUID()
        book.title = metadata.title
        book.author = metadata.author
        book.language = metadata.language
        book.coverImageData = metadata.coverImageData
        book.filePath = fileName
        book.fileFormat = "epub"
        book.fileSize = fileSize
        book.checksum = checksum
        book.totalPages = Int32(metadata.totalPages)
        book.createdAt = Date()
        book.updatedAt = Date()

        let libraryItem = LibraryItem(context: context)
        libraryItem.id = UUID()
        libraryItem.book = book
        libraryItem.status = .wantToRead
        libraryItem.addedAt = Date()
        libraryItem.lastAccessedAt = Date()
        libraryItem.isFavorite = false
        libraryItem.rating = 0
        libraryItem.sortOrder = Int32(Date().timeIntervalSince1970) // 使用时间戳作为排序顺序

        let readingProgress = ReadingProgress(context: context)
        readingProgress.id = UUID()
        readingProgress.book = book
        readingProgress.currentPage = 0
        let initialPosition: [String: Any] = [
            "chapterIndex": 0,
            "pageIndex": 0,
            "totalPages": 1,
            "globalPage": 1,
            "bookTotalPages": max(metadata.totalPages, 1)
        ]
        if let positionData = try? JSONSerialization.data(withJSONObject: initialPosition),
           let positionString = String(data: positionData, encoding: .utf8) {
            readingProgress.currentPosition = positionString
        }
        readingProgress.progressPercentage = 0.0
        readingProgress.lastReadAt = Date()
        readingProgress.totalReadingTime = 0
        readingProgress.detailedReadingTime = 0
        readingProgress.skimmingReadingTime = 0
        readingProgress.createdAt = Date()
        readingProgress.updatedAt = Date()
        book.readingProgress = readingProgress
        book.metadata = chapterJSON
        configure(book)

        do {
            try context.save()
        } catch {
            context.delete(book)
            throw error
        }
        return book
    }

    private static func checkForDuplicate(checksum: String, context: NSManagedObjectContext) throws {
        let request: NSFetchRequest<Book> = Book.fetchRequest()
        request.predicate = NSPredicate(format: "checksum == %@", checksum)
        request.fetchLimit = 1
        
        if let existing = try context.fetch(request).first {
            throw BookImportError.bookAlreadyExists(existing.displayTitle)
        }
    }
    
    @MainActor
    private func updateProgress(_ progress: Double) {
        importProgress = progress
    }
}

enum BookImportError: Error, LocalizedError {
    case unsupportedFormat
    case bookAlreadyExists(String)
    case fileNotAccessible
    case parseError(String)
    case saveError(String)
    
    var errorDescription: String? {
        switch self {
        case .unsupportedFormat:
            return NSLocalizedString("library.import.error.unsupported_format", comment: "")
        case .bookAlreadyExists(let title):
            let format = NSLocalizedString("library.import.error.book_exists_format", comment: "")
            return String(format: format, title)
        case .fileNotAccessible:
            return NSLocalizedString("library.import.error.file_not_accessible", comment: "")
        case .parseError(let message):
            let format = NSLocalizedString("library.import.error.parse_failed_format", comment: "")
            return String(format: format, message)
        case .saveError(let message):
            let format = NSLocalizedString("library.import.error.save_failed_format", comment: "")
            return String(format: format, message)
        }
    }

    static func message(for error: Error) -> String {
        if let importError = error as? BookImportError {
            return importError.errorDescription ?? NSLocalizedString("library.import.error.generic", comment: "")
        }

        if let parseError = error as? EPubParseError {
            return parseError.errorDescription ?? NSLocalizedString("library.import.error.epub_parse_failed", comment: "")
        }

        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotConnectToHost, .cannotFindHost:
                return NSLocalizedString("library.import.error.network_unavailable", comment: "")
            case .cancelled:
                return NSLocalizedString("library.import.error.cancelled", comment: "")
            default:
                break
            }
        }

        let nsError = error as NSError
        if nsError.domain == NSCocoaErrorDomain {
            switch nsError.code {
            case NSUserCancelledError:
                return NSLocalizedString("library.import.error.cancelled", comment: "")
            case NSFileReadNoSuchFileError:
                return NSLocalizedString("library.import.error.file_not_found", comment: "")
            case NSFileReadNoPermissionError, NSFileWriteNoPermissionError:
                return NSLocalizedString("library.import.error.no_permission", comment: "")
            case NSFileReadCorruptFileError:
                return NSLocalizedString("library.import.error.file_corrupted", comment: "")
            case NSFileWriteOutOfSpaceError:
                return NSLocalizedString("library.import.error.no_space", comment: "")
            default:
                break
            }
        }

        return NSLocalizedString("library.import.error.generic", comment: "")
    }
}

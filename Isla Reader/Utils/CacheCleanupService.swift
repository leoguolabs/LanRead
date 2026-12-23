//
//  CacheCleanupService.swift
//  LanRead
//
//  Created by AI Assistant on 2025/3/10.
//

import Foundation
import CoreData

struct CacheUsage {
    let cacheDirectoryBytes: Int64
    let aiSummaryBytes: Int64
    let skimmingSummaryBytes: Int64
    
    var totalBytes: Int64 {
        cacheDirectoryBytes + aiSummaryBytes + skimmingSummaryBytes
    }
}

final class CacheCleanupService {
    static let shared = CacheCleanupService()
    
    private let skimmingService: SkimmingModeService
    
    init(skimmingService: SkimmingModeService = .shared) {
        self.skimmingService = skimmingService
    }
    
    func currentUsage(context: NSManagedObjectContext) async -> CacheUsage {
        let directoryBytes = Int64(URLCache.shared.currentDiskUsage)
        let coreDataBreakdown = await coreDataUsage(context: context)
        
        return CacheUsage(
            cacheDirectoryBytes: directoryBytes,
            aiSummaryBytes: coreDataBreakdown.aiBytes,
            skimmingSummaryBytes: coreDataBreakdown.skimmingBytes
        )
    }
    
    func clearCaches(context: NSManagedObjectContext) async throws -> CacheUsage {
        DebugLogger.info("CacheCleanupService: 开始清理缓存")
        
        // System caches include open SQLite stores. Use their APIs and
        // never unlink the contents of the entire Library/Caches directory.
        URLCache.shared.removeAllCachedResponses()
        RecommendationCatalog.discardLegacyBrowseCache()
        EPubParser.clearMetadataCache()
        await MainActor.run { ReaderWebView.clearRenderedHTML() }

        let clearedCoreData = try await clearCoreDataCaches(context: context)
        DebugLogger.info("CacheCleanupService: 清理了 Core Data 缓存 ai=\(clearedCoreData.aiBytes) bytes, skimming=\(clearedCoreData.skimmingBytes) bytes")
        
        skimmingService.clearInMemoryCache()
        
        let usage = await currentUsage(context: context)
        DebugLogger.success("CacheCleanupService: 清理完成，剩余 \(usage.totalBytes) bytes")
        return usage
    }
    
    static func formattedSize(from bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useKB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
    
    // MARK: - Private Helpers
    
    private func coreDataUsage(context: NSManagedObjectContext) async -> (aiBytes: Int64, skimmingBytes: Int64) {
        await context.perform {
            let request: NSFetchRequest<Book> = Book.fetchRequest()
            request.predicate = NSPredicate(format: "fileFormat != %@ OR fileFormat == nil", PublishedReadingGuide.fileFormat)
            let books = (try? context.fetch(request)) ?? []
            var aiBytes: Int64 = 0
            var skimmingBytes: Int64 = 0
            
            for book in books {
                aiBytes += Int64(book.aiSummary?.lengthOfBytes(using: .utf8) ?? 0)
                aiBytes += Int64(book.aiKeyPoints?.lengthOfBytes(using: .utf8) ?? 0)
                skimmingBytes += Int64(book.skimmingSummaries?.lengthOfBytes(using: .utf8) ?? 0)
            }
            
            return (aiBytes, skimmingBytes)
        }
    }
    
    private func clearCoreDataCaches(context: NSManagedObjectContext) async throws -> (aiBytes: Int64, skimmingBytes: Int64) {
        try await context.perform {
            let request: NSFetchRequest<Book> = Book.fetchRequest()
            // For downloaded editions the overview and chapters are the book's published content.
            request.predicate = NSPredicate(format: "fileFormat != %@ OR fileFormat == nil", PublishedReadingGuide.fileFormat)
            let books = try context.fetch(request)
            var aiBytes: Int64 = 0
            var skimmingBytes: Int64 = 0
            
            for book in books {
                if let summary = book.aiSummary {
                    aiBytes += Int64(summary.lengthOfBytes(using: .utf8))
                    book.aiSummary = nil
                }
                
                if let keyPoints = book.aiKeyPoints {
                    aiBytes += Int64(keyPoints.lengthOfBytes(using: .utf8))
                    book.aiKeyPoints = nil
                }
                
                if book.aiSummaryGeneratedAt != nil {
                    book.aiSummaryGeneratedAt = nil
                }
                
                if let skimming = book.skimmingSummaries {
                    skimmingBytes += Int64(skimming.lengthOfBytes(using: .utf8))
                    book.skimmingSummaries = nil
                }
            }
            
            if context.hasChanges {
                try context.save()
            }
            
            return (aiBytes, skimmingBytes)
        }
    }
}

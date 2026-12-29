//
//  ReadingProgress.swift
//  LanRead
//
//  Created by 郭亮 on 2025/9/10.
//

import Foundation
import CoreData

@objc(ReadingProgress)
public class ReadingProgress: NSManagedObject {
    
}

extension ReadingProgress {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<ReadingProgress> {
        return NSFetchRequest<ReadingProgress>(entityName: "ReadingProgress")
    }
    
    @NSManaged public var id: UUID
    @NSManaged public var currentPage: Int32
    @NSManaged public var currentChapter: String?
    @NSManaged public var currentPosition: String? // JSON string for detailed position
    @NSManaged public var progressPercentage: Double
    @NSManaged public var lastReadAt: Date
    @NSManaged public var totalReadingTime: Int64 // in seconds
    @NSManaged public var dailyReadingTimes: Data?
    @NSManaged public var detailedReadingTime: Int64 // in seconds
    @NSManaged public var skimmingReadingTime: Int64 // in seconds
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    
    // Relationship
    @NSManaged public var book: Book
    
}

extension ReadingProgress: Identifiable {
    var effectiveDetailedReadingTime: Int64 {
        if detailedReadingTime == 0 && skimmingReadingTime == 0 && totalReadingTime > 0 {
            return totalReadingTime
        }
        return detailedReadingTime
    }

    @discardableResult
    func migrateLegacyReadingTimeBucketsIfNeeded() -> Bool {
        guard detailedReadingTime == 0,
              skimmingReadingTime == 0,
              totalReadingTime > 0 else {
            return false
        }

        detailedReadingTime = totalReadingTime
        return true
    }
    
    enum ReadingMode { case detailed, skimming }

    struct TimeTotals: Codable, Equatable {
        var detailed: Int64 = 0
        var skimming: Int64 = 0
    }

    private struct ReadingDay: Codable {
        let date: Date
        var totals: TimeTotals
    }

    private var readingDays: [ReadingDay] {
        guard let dailyReadingTimes else { return [] }
        return (try? PropertyListDecoder().decode([ReadingDay].self, from: dailyReadingTimes)) ?? []
    }

    func recordReadingTime(_ seconds: Int, endingAt end: Date, mode: ReadingMode, calendar: Calendar = .current) {
        guard seconds > 0 else { return }
        migrateLegacyReadingTimeBucketsIfNeeded()
        var days = readingDays
        var remaining = Int64(seconds)
        var cursor = end.addingTimeInterval(-Double(seconds))
        while remaining > 0, let day = calendar.dateInterval(of: .day, for: cursor) {
            let portion = min(remaining, max(1, Int64(day.end.timeIntervalSince(cursor).rounded())))
            let index: Int
            if let existing = days.lastIndex(where: { $0.date == day.start }) {
                index = existing
            } else {
                index = days.endIndex
                days.append(ReadingDay(date: day.start, totals: TimeTotals()))
            }

            switch mode {
            case .detailed: days[index].totals.detailed += portion
            case .skimming: days[index].totals.skimming += portion
            }
            remaining -= portion
            cursor = day.end
        }
        dailyReadingTimes = try? PropertyListEncoder().encode(days)
        totalReadingTime += Int64(seconds)
        switch mode {
        case .detailed: detailedReadingTime += Int64(seconds)
        case .skimming: skimmingReadingTime += Int64(seconds)
        }
        lastReadAt = end
        updatedAt = end
    }

    func timeRead(in interval: DateInterval) -> TimeTotals {
        // Older versions kept only lifetime totals. They belong to this period
        // with certainty only if the entire reading history fits inside it.
        if createdAt >= interval.start, lastReadAt < interval.end {
            return TimeTotals(detailed: effectiveDetailedReadingTime, skimming: skimmingReadingTime)
        }
        var totals = TimeTotals()
        for day in readingDays where day.date >= interval.start && day.date < interval.end {
            totals.detailed += day.totals.detailed
            totals.skimming += day.totals.skimming
        }
        return totals
    }

    var hasRecordedReading: Bool {
        effectiveDetailedReadingTime > 0 || skimmingReadingTime > 0 || progressPercentage > 0 || currentPage > 0
    }

    var hasReadingActivity: Bool {
        hasRecordedReading || book.libraryItem?.status == .reading || book.libraryItem?.status == .finished
    }

    var formattedProgress: String {
        return String(format: "%.1f%%", progressPercentage * 100)
    }
    
    var formattedReadingTime: String {
        Self.formattedDuration(totalReadingTime, language: AppSettings.shared.language)
    }

    static func formattedDuration(_ seconds: Int64, language: AppLanguage) -> String {
        let style = Duration.UnitsFormatStyle(
            allowedUnits: [.hours, .minutes],
            width: language.isChinese ? .abbreviated : .narrow,
            zeroValueUnits: seconds >= 3600 ? .show(length: 1) : .hide,
            fractionalPart: .hide(rounded: .down)
        )
        return Duration.seconds(seconds).formatted(style.locale(language.locale))
    }
    
    var isRecentlyRead: Bool {
        let calendar = Calendar.current
        return calendar.isDateInToday(lastReadAt) || calendar.isDateInYesterday(lastReadAt)
    }
    
}

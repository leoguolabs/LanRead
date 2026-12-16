import CoreData
import Foundation
import Testing
@testable import LanRead

struct ReadingStatisticsTests {
    @MainActor @Test
    func excludesUnreadImportsAndAllocatesReadingAcrossWeekBoundaries() throws {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        let formatter = ISO8601DateFormatter()
        let created = try #require(formatter.date(from: "2026-11-30T10:00:00Z"))
        let monday = try #require(formatter.date(from: "2026-12-07T00:00:10Z"))
        let tuesday = try #require(formatter.date(from: "2026-12-08T11:00:00Z"))
        let week = try #require(calendar.dateInterval(of: .weekOfYear, for: tuesday))
        let month = try #require(calendar.dateInterval(of: .month, for: tuesday))
        let year = try #require(calendar.dateInterval(of: .year, for: tuesday))
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.container.viewContext
        let book = Book(context: context)
        let progress = ReadingProgress(context: context)
        progress.book = book
        progress.currentPage = 0
        progress.progressPercentage = 0
        progress.createdAt = created
        progress.lastReadAt = created
        progress.totalReadingTime = 0
        progress.detailedReadingTime = 0
        progress.skimmingReadingTime = 0
        #expect(!progress.hasReadingActivity)

        // Legacy import. The cumulative 10 minutes have no individual dates.
        progress.totalReadingTime = 600
        #expect(progress.hasReadingActivity)
        progress.recordReadingTime(70, endingAt: monday, mode: .skimming, calendar: calendar)
        progress.recordReadingTime(60, endingAt: tuesday, mode: .detailed, calendar: calendar)
        #expect(progress.timeRead(in: week) == .init(detailed: 60, skimming: 10))
        #expect(progress.timeRead(in: month) == .init(detailed: 60, skimming: 70))
        #expect(progress.timeRead(in: year) == .init(detailed: 660, skimming: 70))
        #expect(progress.totalReadingTime == 730)
    }

    @Test @MainActor
    func reminderResumesTheLastOpenedBookAndIgnoresNewerImports() {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.container.viewContext
        let day = Date(timeIntervalSince1970: 1_700_000_000)
        func progress(_ seconds: Int64, lastReadAfter: Double) -> ReadingProgress {
            let book = Book(context: context)
            let progress = ReadingProgress(context: context)
            progress.book = book
            progress.totalReadingTime = seconds
            progress.detailedReadingTime = seconds
            progress.lastReadAt = day.addingTimeInterval(lastReadAfter)
            return progress
        }

        let unread = progress(0, lastReadAfter: 120)
        let earlier = progress(10, lastReadAfter: 30)
        let latest = progress(3, lastReadAfter: 80)
        #expect(ReadingReminderCoordinator.mostRecentlyReadBook(in: [unread]) == nil)
        #expect(ReadingReminderCoordinator.mostRecentlyReadBook(in: [unread, latest, earlier]) == latest.book)
    }

    @Test
    func clearRemovesTodaysReadingAndEarnedAchievements() throws {
        let suite = "reading-reset-\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let daily = ReadingDailyStatsStore(defaults: defaults)
        let achievements = AchievementStore(defaults: defaults)
        let metrics = AchievementMetrics(totalBooks: 1, startedBooks: 1, completedBooks: 0,
                                         detailedReadingSeconds: 120, skimmingReadingSeconds: 0,
                                         totalReadingSeconds: 120, highlightCount: 0, bookmarkCount: 0)
        let justAfterMidnight = Calendar.current.startOfDay(for: Date()).addingTimeInterval(10)
        daily.addReadingSeconds(70, endingAt: justAfterMidnight)
        #expect(daily.todayReadingSeconds() == 10)
        daily.addReadingSeconds(110, endingAt: justAfterMidnight.addingTimeInterval(110))
        achievements.evaluateAndPresent(metrics: metrics)
        #expect(daily.todayReadingMinutes() == 2)
        #expect(achievements.currentUnlockEvent != nil)

        daily.reset()
        achievements.reset()
        #expect(achievements.currentUnlockEvent == nil)
        #expect(achievements.unlockedCount() == 0)
        #expect(AchievementStore(defaults: defaults).unlockedCount() == 0)
        #expect(ReadingDailyStatsStore(defaults: defaults).todayReadingSeconds() == 0)
    }
}

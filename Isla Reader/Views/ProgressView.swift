//
//  ProgressView.swift
//  LanRead
//
//  Created by 郭亮 on 2025/9/10.
//

import SwiftUI
import CoreData

struct ReadingProgressView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var appSettings = AppSettings.shared
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \ReadingProgress.lastReadAt, ascending: false)],
        animation: .default)
    private var readingProgresses: FetchedResults<ReadingProgress>

    @FetchRequest(sortDescriptors: [], animation: .default)
    private var books: FetchedResults<Book>

    @FetchRequest(sortDescriptors: [], animation: .default)
    private var highlights: FetchedResults<Highlight>

    @FetchRequest(sortDescriptors: [], animation: .default)
    private var bookmarks: FetchedResults<Bookmark>
    
    @State private var selectedTimeRange: TimeRange = .week
    @State private var readerLaunchTarget: ReaderLaunchTarget? = nil
    @ObservedObject private var achievementStore = AchievementStore.shared

    private struct RecentlyReadEntry: Identifiable {
        let progress: ReadingProgress
        let book: Book
        let time: ReadingProgress.TimeTotals

        var id: NSManagedObjectID { progress.objectID }
    }
    
    enum TimeRange: String, CaseIterable {
        case week = "week"
        case month = "month"
        case year = "year"
        
        var displayNameKey: LocalizedStringKey {
            switch self {
            case .week:
                return "progress.time_range.week"
            case .month:
                return "progress.time_range.month"
            case .year:
                return "progress.time_range.year"
            }
        }
    }
    
    private var recentlyReadEntries: [RecentlyReadEntry] {
        let component: Calendar.Component
        switch selectedTimeRange {
        case .week: component = .weekOfYear
        case .month: component = .month
        case .year: component = .year
        }
        guard let interval = Calendar.current.dateInterval(of: component, for: Date()) else { return [] }

        return readingProgresses.compactMap { progress in
            guard let book = resolvedBook(for: progress), progress.hasReadingActivity else { return nil }
            let time = progress.timeRead(in: interval)
            let lastReadInRange = interval.start <= progress.lastReadAt && progress.lastReadAt < interval.end
            guard lastReadInRange || time.detailed > 0 || time.skimming > 0 else { return nil }
            return RecentlyReadEntry(progress: progress, book: book, time: time)
        }
    }

    private var achievementMetrics: AchievementMetrics {
        AchievementMetrics.current(
            readingProgresses: Array(readingProgresses),
            books: Array(books),
            highlights: Array(highlights),
            bookmarks: Array(bookmarks)
        )
    }
    
    var body: some View {
        let entries = recentlyReadEntries
        let readableEntries = entries.filter { !GuideRestrictions.isHidden($0.book) }
        let detailedSeconds = entries.reduce(Int64(0)) { $0 + $1.time.detailed }
        let skimmingSeconds = entries.reduce(Int64(0)) { $0 + $1.time.skimming }
        let totalMinutes = Int((detailedSeconds + skimmingSeconds) / 60)
        let progressSum = entries.reduce(0.0) { $0 + $1.progress.progressPercentage }
        let averageProgress = entries.isEmpty ? 0 : progressSum / Double(entries.count)

        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    let reviewable = highlights.filter {
                        !$0.isDeleted && !$0.book.isDeleted && $0.book.libraryItem != nil
                            && !GuideRestrictions.isHidden($0.book) && !$0.selectedText.isEmpty
                    }
                    if !reviewable.isEmpty {
                        DailyHighlightCard(highlights: reviewable)
                            .padding(.horizontal)
                    }

                    // Time Range Picker
                    Picker(NSLocalizedString("progress.time_range", comment: ""), selection: $selectedTimeRange) {
                        ForEach(TimeRange.allCases, id: \.rawValue) { range in
                            Text(range.displayNameKey).tag(range)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding(.horizontal)
                    
                    // Statistics Cards
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 16) {
                        StatCard(
                            title: "progress.detailed_reading_time",
                            value: ReadingProgress.formattedDuration(detailedSeconds, language: appSettings.language),
                            icon: "clock"
                        )

                        StatCard(
                            title: "progress.skimming_reading_time",
                            value: ReadingProgress.formattedDuration(skimmingSeconds, language: appSettings.language),
                            icon: "bolt.horizontal.circle"
                        )
                        
                        StatCard(
                            title: "progress.average_progress",
                            value: String(format: "%.1f%%", averageProgress * 100),
                            icon: "chart.line.uptrend.xyaxis"
                        )
                        
                        StatCard(
                            title: "progress.books_read",
                            value: "\(entries.count)",
                            icon: "books.vertical"
                        )

                        StatCard(
                            title: "progress.completed_books",
                            value: "\(entries.filter(isCompleted).count)",
                            icon: "checkmark.seal"
                        )
                        
                        StatCard(
                            title: "progress.goal_achievement",
                            value: goalAchievementText(totalMinutes: totalMinutes),
                            icon: "target"
                        )
                    }
                    .padding(.horizontal)
                    
                    // Reading Goal Section
                    ReadingGoalCard(
                        dailyGoal: appSettings.dailyReadingGoal,
                        currentProgress: totalMinutes,
                        timeRange: selectedTimeRange
                    )
                    .padding(.horizontal)

                    AchievementSummarySection(
                        metrics: achievementMetrics,
                        store: achievementStore
                    )
                    .padding(.horizontal)
                    
                    // Recent Reading Activity
                    if !readableEntries.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text(NSLocalizedString("progress.recent_reads", comment: ""))
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                Spacer()
                            }
                            .padding(.horizontal)
                            
                            ForEach(readableEntries.prefix(5)) { entry in
                                RecentReadingCard(
                                    progress: entry.progress,
                                    book: entry.book,
                                    onContinueReading: {
                                        continueReading(entry.book)
                                    }
                                )
                                    .padding(.horizontal)
                            }
                        }
                    }
                    
                    Spacer(minLength: 100)
                }
                .padding(.vertical)
            }
            .lanReadPage()
            .navigationTitle(NSLocalizedString("progress.title", comment: ""))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.large)
            #endif
            .fullScreenCover(item: $readerLaunchTarget) { target in
                NavigationStack {
                    ReaderView(book: target.book, initialLocation: target.location)
                        .navigationBarHidden(true)
                }
                .environment(\.managedObjectContext, viewContext)
            }
            .onAppear {
                cleanupInvalidReadingProgresses()
                migrateLegacyReadingTimeBucketsIfNeeded()
            }
        }
    }
    
    private func goalAchievementText(totalMinutes: Int) -> String {
        let daysInRange = daysInCurrentRange()
        let targetMinutes = appSettings.dailyReadingGoal * daysInRange
        
        if targetMinutes > 0 {
            let percentage = min(100, (totalMinutes * 100) / targetMinutes)
            return "\(percentage)%"
        }
        return "0%"
    }
    
    private func daysInCurrentRange() -> Int {
        switch selectedTimeRange {
        case .week:
            return 7
        case .month:
            return Calendar.current.range(of: .day, in: .month, for: Date())?.count ?? 30
        case .year:
            return Calendar.current.range(of: .day, in: .year, for: Date())?.count ?? 365
        }
    }
    
    private func continueReading(_ book: Book) {
        DebugLogger.info("ReadingProgressView: 继续阅读 - \(book.displayTitle)")
        readerLaunchTarget = ReaderLaunchTarget(book: book)
    }

    private func resolvedBook(for progress: ReadingProgress) -> Book? {
        guard let rawBook = progress.primitiveValue(forKey: #keyPath(ReadingProgress.book)) as? Book else {
            return nil
        }

        do {
            guard let existingBook = try viewContext.existingObject(with: rawBook.objectID) as? Book,
                  !existingBook.isDeleted else {
                return nil
            }
            return existingBook
        } catch {
            DebugLogger.warning("ReadingProgressView: 跳过失效的阅读记录，无法解析 Book - \(error.localizedDescription)")
            return nil
        }
    }

    private func cleanupInvalidReadingProgresses() {
        let invalidProgresses = readingProgresses.filter { resolvedBook(for: $0) == nil }
        guard !invalidProgresses.isEmpty else { return }

        invalidProgresses.forEach(viewContext.delete)

        do {
            try viewContext.save()
            DebugLogger.info("ReadingProgressView: 已清理 \(invalidProgresses.count) 条失效阅读记录")
        } catch {
            DebugLogger.error("ReadingProgressView: 清理失效阅读记录失败", error: error)
            viewContext.rollback()
        }
    }

    private func migrateLegacyReadingTimeBucketsIfNeeded() {
        let migratedCount = readingProgresses.reduce(0) { count, progress in
            count + (progress.migrateLegacyReadingTimeBucketsIfNeeded() ? 1 : 0)
        }

        guard migratedCount > 0 else { return }

        do {
            try viewContext.save()
            DebugLogger.info("ReadingProgressView: 已迁移 \(migratedCount) 条旧版阅读时长数据")
        } catch {
            DebugLogger.error("ReadingProgressView: 迁移旧版阅读时长数据失败", error: error)
            viewContext.rollback()
        }
    }

    private func isCompleted(_ entry: RecentlyReadEntry) -> Bool {
        if let libraryItem = entry.book.libraryItem {
            return libraryItem.status == .finished
        }
        return entry.progress.progressPercentage >= 0.99
    }
}

struct StatCard: View {
    let title: LocalizedStringKey
    let value: String
    let icon: String
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(LanReadColors.accent)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text(title)
                    .font(.caption)
                    .foregroundColor(LanReadColors.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(LanReadColors.surface)
        .cornerRadius(12)
    }
}

struct ReadingGoalCard: View {
    let dailyGoal: Int
    let currentProgress: Int
    let timeRange: ReadingProgressView.TimeRange
    
    private var totalGoal: Int {
        let days = daysInCurrentRange()
        return dailyGoal * days
    }
    
    private var progressPercentage: Double {
        guard totalGoal > 0 else { return 0 }
        return min(1.0, Double(currentProgress) / Double(totalGoal))
    }
    
    private func daysInCurrentRange() -> Int {
        switch timeRange {
        case .week:
            return 7
        case .month:
            return Calendar.current.range(of: .day, in: .month, for: Date())?.count ?? 30
        case .year:
            return Calendar.current.range(of: .day, in: .year, for: Date())?.count ?? 365
        }
    }
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(NSLocalizedString("progress.daily_goal.title", comment: ""))
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    Text(String(format: NSLocalizedString("progress.daily_goal.minutes_format", comment: ""), dailyGoal))
                        .font(.subheadline)
                        .foregroundColor(LanReadColors.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(currentProgress)/\(totalGoal)")
                        .font(.title3)
                        .fontWeight(.semibold)
                    
                    Text(NSLocalizedString("common.minutes", comment: ""))
                        .font(.caption)
                        .foregroundColor(LanReadColors.secondary)
                }
            }
            
            // Progress Bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(LanReadColors.selection)
                        .frame(height: 8)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(LanReadColors.accent)
                        .frame(width: geometry.size.width * progressPercentage, height: 8)
                        .animation(.easeInOut(duration: 0.5), value: progressPercentage)
                }
            }
            .frame(height: 8)
            
            HStack {
                Text(String(format: NSLocalizedString("progress.completed.format", comment: ""), progressPercentage * 100))
                    .font(.caption)
                    .foregroundColor(LanReadColors.secondary)
                
                Spacer()
                
                if progressPercentage >= 1.0 {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(LanReadColors.success)
                        Text(NSLocalizedString("progress.goal_achieved", comment: ""))
                            .foregroundColor(LanReadColors.success)
                    }
                    .font(.caption)
                    .fontWeight(.medium)
                }
            }
        }
        .padding()
        .background(LanReadColors.surface)
        .cornerRadius(12)
    }
}

struct RecentReadingCard: View {
    @Environment(\.locale) private var locale
    let progress: ReadingProgress
    let book: Book
    var onContinueReading: (() -> Void)? = nil
    
    var body: some View {
        Button(action: {
            onContinueReading?()
        }) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(LanReadColors.accent)
                        .frame(width: 50, height: 70)
                    
                    if let coverImage = book.coverImage {
                        coverImage
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 50, height: 70)
                            .clipped()
                            .cornerRadius(8)
                    } else {
                        Image(systemName: "book.closed")
                            .font(.title3)
                            .foregroundColor(LanReadColors.paper)
                    }
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(book.displayTitle)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .lineLimit(2)
                    
                    Text(book.displayAuthor)
                        .font(.caption)
                        .foregroundColor(LanReadColors.secondary)
                        .lineLimit(1)
                    
                    HStack {
                        Text(progress.formattedProgress)
                            .font(.caption)
                            .foregroundColor(LanReadColors.accent)
                            .fontWeight(.medium)
                        
                        Spacer()
                        
                        Text(formatLastRead(progress.lastReadAt))
                            .font(.caption)
                            .foregroundColor(LanReadColors.secondary)
                    }
                }
                
                Spacer()
            }
            .padding()
            .background(LanReadColors.surface)
            .cornerRadius(12)
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
    
    private func formatLastRead(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = locale
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

#Preview {
    ReadingProgressView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}

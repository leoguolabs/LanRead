import Foundation

/// Only identifiers and review dates are persisted. The quotes stay in Core Data.
struct DailyHighlightReview: Codable {
    static let storageKey = "reading.dailyHighlightReview.v1"

    struct Candidate: Equatable {
        let id: UUID
        let book: UUID
        let createdAt: Date
    }

    private struct History: Codable {
        var lastSeen: Date?
        var nextReview: Date?
        var revisit = false
    }

    private var history: [UUID: History] = [:]
    private var day: Date?
    private(set) var ids: [UUID] = []
    private(set) var completed: Set<UUID> = []
    private(set) var current: UUID?

    var pending: [UUID] { ids.filter { !completed.contains($0) } }
    var finished: Bool { !ids.isEmpty && pending.isEmpty }

    mutating func refresh(_ candidates: [Candidate], now: Date = Date(), calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        if day != today {
            day = today
            ids = []
            current = nil
            completed = []
        }
        let available = Set(candidates.map(\.id))
        ids.removeAll { !available.contains($0) }
        completed.formIntersection(ids)
        history = history.filter { available.contains($0.key) }

        if ids.count < 3 {
            // A new import or deletion can fill a gap. Never reshuffle surviving cards mid-day.
            var pool = candidates.filter {
                !ids.contains($0.id) && (history[$0.id]?.nextReview ?? .distantPast) <= today
            }
            pool.sort { lhs, rhs in
                let left = history[lhs.id]
                let right = history[rhs.id]
                let leftSeen = left?.lastSeen ?? .distantPast
                let rightSeen = right?.lastSeen ?? .distantPast
                if leftSeen != rightSeen { return leftSeen < rightSeen }
                if lhs.createdAt != rhs.createdAt { return lhs.createdAt < rhs.createdAt }
                return lhs.id.uuidString < rhs.id.uuidString
            }
            var coveredBooks = Set(candidates.filter { ids.contains($0.id) }.map(\.book))
            while ids.count < 3, !pool.isEmpty {
                let index = pool.firstIndex { history[$0.id]?.revisit == true }
                    ?? pool.firstIndex { !coveredBooks.contains($0.book) }
                    ?? 0
                let choice = pool.remove(at: index)
                ids.append(choice.id)
                coveredBooks.insert(choice.book)
            }
        }
        if current == nil || !pending.contains(where: { $0 == current }) {
            current = pending.first
        }
        markSeen()
    }

    mutating func advance() {
        let remaining = pending
        guard let current, let index = remaining.firstIndex(of: current) else { return }
        self.current = remaining[(index + 1) % remaining.count]
        markSeen()
    }

    mutating func respond(revisit: Bool, calendar: Calendar = .current) {
        guard let current, let day, let index = pending.firstIndex(of: current) else { return }
        let next = calendar.date(byAdding: .day, value: revisit ? 1 : 7, to: day)
        history[current] = History(lastSeen: day, nextReview: next, revisit: revisit)
        completed.insert(current)
        let remaining = pending
        self.current = remaining.isEmpty ? nil : remaining[index % remaining.count]
        markSeen()
    }

    private mutating func markSeen() {
        if let current { history[current, default: History()].lastSeen = day }
    }
}

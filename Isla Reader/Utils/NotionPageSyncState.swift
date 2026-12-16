//
//  NotionPageSyncState.swift
//  LanRead
//

import CryptoKit
import Foundation

struct NotionHighlightChange: Codable, Sendable {
    let id: UUID
    let previousQuoteHash: String?
    let previousNoteHash: String?
    let deleted: Bool

    init(id: UUID, previousText: String?, previousNote: String?, deleted: Bool) {
        self.id = id
        previousQuoteHash = NotionPageSyncState.exportedTextHash(previousText)
        previousNoteHash = NotionPageSyncState.exportedTextHash(previousNote)
        self.deleted = deleted
    }
}

struct NotionPageSyncState: Codable {
    struct Receipt: Codable {
        let blockID: String
        let textHash: String
        var editedInNotion = false
        var awaitingConfirmation = false
    }

    struct HighlightBlocks: Codable {
        var quote: Receipt?
        var note: Receipt?
    }

    struct AppendItem: Codable {
        let type: String
        let textHash: String
        let highlightID: UUID?
        let heading: String?

        init(block: Block, highlightID: UUID?) throws {
            guard let type = block["type"]?.stringValue else { throw NotionAPIError.invalidPayload }
            self.type = type
            let text = NotionPageSyncState.text(of: block)
            textHash = NotionPageSyncState.hash(text)
            self.highlightID = highlightID
            heading = type == "heading_2" ? text : nil
        }

        func matches(_ block: Block) -> Bool {
            type == block["type"]?.stringValue && textHash == NotionPageSyncState.hash(NotionPageSyncState.text(of: block))
        }
    }

    struct PendingAppend: Codable {
        let items: [AppendItem]
        let anchorID: String?
        let atEnd: Bool
    }

    let botID: String
    var highlights: [UUID: HighlightBlocks] = [:]
    // A later offline edit or deletion may be the first event that reveals a legacy block's original text.
    private var unclaimed: [String: [HighlightBlocks]] = [:]
    var hasNotesHeading = false
    var lastHeading: String?
    var lastBlockID: String?
    var needsBackfill = true
    var pending: PendingAppend?

    mutating func recordAppend(_ pending: PendingAppend, ids: [String]) {
        for (item, id) in zip(pending.items, ids) {
            if let highlightID = item.highlightID {
                let receipt = Receipt(blockID: id, textHash: item.textHash)
                if item.type == "quote" {
                    highlights[highlightID, default: HighlightBlocks()].quote = receipt
                } else if item.type == "callout" {
                    highlights[highlightID, default: HighlightBlocks()].note = receipt
                }
            }
            if item.type == "heading_1" { hasNotesHeading = true }
            if let heading = item.heading { lastHeading = heading }
        }
        if pending.atEnd || pending.anchorID == lastBlockID {
            lastBlockID = ids.last
        }
        self.pending = nil
    }

    static func text(of block: Block) -> String {
        guard let type = block["type"]?.stringValue,
              let richText = block[type]?.objectValue?["rich_text"]?.arrayValue else { return "" }
        return richText.compactMap { span in
            let value = span.objectValue
            return value?["plain_text"]?.stringValue ?? value?["text"]?.objectValue?["content"]?.stringValue
        }.joined()
    }

    static func exportedTextHash(_ rawText: String?) -> String? {
        guard let text = rawText?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
        return hash(BlockBuilder.normalizedContent(text))
    }

    static func hash(_ text: String) -> String {
        Data(SHA256.hash(data: Data(text.utf8))).base64EncodedString()
    }
}

// Use an atomic file per destination page. The pending request must be on disk before sending it.
struct NotionPageSyncStateStore {
    var directory: URL = URL.applicationSupportDirectory.appendingPathComponent("LanReadNotionBlocks", isDirectory: true)

    private func file(for pageID: String) -> URL {
        let name = NotionPageSyncState.hash(pageID).replacingOccurrences(of: "/", with: "_")
        return directory.appendingPathComponent(name).appendingPathExtension("json")
    }

    func load(pageID: String) throws -> NotionPageSyncState? {
        do {
            return try JSONDecoder().decode(NotionPageSyncState.self, from: Data(contentsOf: file(for: pageID)))
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return nil
        }
    }

    func save(_ state: NotionPageSyncState, pageID: String) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(state).write(to: file(for: pageID), options: .atomic)
    }

    func clear() throws {
        do {
            try FileManager.default.removeItem(at: directory)
        } catch let error as CocoaError where error.code == .fileNoSuchFile {
            return
        }
    }
}

extension NotionPageSyncState {
    // A timeout or a crash can happen after Notion has committed a batch but before we save its IDs.
    func findPendingAppend(_ append: PendingAppend, in blocks: [Block]) -> [String]? {
        let receipts = Array(highlights.values) + unclaimed.values.flatMap { $0 }
        let knownIDs = Set(receipts.flatMap { [$0.quote?.blockID, $0.note?.blockID].compactMap { $0 } })
        let anchor = append.anchorID.flatMap { id in blocks.firstIndex { $0["id"]?.stringValue == id } }
        let start = anchor.map { $0 + 1 } ?? 0
        let candidates = blocks[start...].filter { block in
            guard let id = block["id"]?.stringValue else { return false }
            return !knownIDs.contains(id) && block["created_by"]?.objectValue?["id"]?.stringValue == botID
        }
        let count = append.items.count
        var longestMatch: [String] = []
        for start in candidates.indices {
            var ids: [String] = []
            for (item, block) in zip(append.items, candidates[start...]) {
                guard item.matches(block), let id = block["id"]?.stringValue else { break }
                ids.append(id)
            }
            if ids.count == count { return ids }
            if ids.count > longestMatch.count { longestMatch = ids }
        }
        return longestMatch.isEmpty ? nil : longestMatch
    }

    static func existingPage(_ blocks: [Block], botID: String) -> Self {
        var state = Self(botID: botID)
        state.lastBlockID = blocks.last?["id"]?.stringValue
        let ownBlocks = blocks.filter { $0["created_by"]?.objectValue?["id"]?.stringValue == botID }
        for (index, block) in ownBlocks.enumerated() {
            switch block["type"]?.stringValue {
            case "heading_1":
                let title = text(of: block)
                if title == NotionPageBlockAppender.notesHeading || title == "📝 Notes" {
                    state.hasNotesHeading = true
                    if title == NotionPageBlockAppender.notesHeading { state.needsBackfill = false }
                }
                state.lastHeading = nil
            case "heading_2":
                state.lastHeading = text(of: block)
            case "quote":
                guard let id = block["id"]?.stringValue else { continue }
                state.needsBackfill = false
                let quote = legacyReceipt(id: id, block: block, botID: botID)
                var entry = HighlightBlocks(quote: quote)
                if index + 1 < ownBlocks.count {
                    let next = ownBlocks[index + 1]
                    if next["type"]?.stringValue == "callout",
                       next["callout"]?.objectValue?["icon"]?.objectValue?["emoji"]?.stringValue == "💡",
                       let noteID = next["id"]?.stringValue {
                        entry.note = legacyReceipt(id: noteID, block: next, botID: botID)
                    }
                }
                state.unclaimed[quote.textHash, default: []].append(entry)
            default:
                break
            }
        }
        return state
    }

    private static func legacyReceipt(id: String, block: Block, botID: String) -> Receipt {
        let editor = block["last_edited_by"]?.objectValue?["id"]?.stringValue
        return Receipt(blockID: id, textHash: hash(text(of: block)), editedInNotion: editor != nil && editor != botID)
    }

    mutating func adoptLegacyBlocks(snapshots: [NotionHighlightSnapshot], changes: [NotionHighlightChange]) -> Bool {
        guard !unclaimed.isEmpty else { return false }
        // New insertions must not consume an identical passage exported from another location.
        let changedIDs = Set(changes.map(\.id))
        var previous = changes.compactMap { change -> (UUID, String, String?)? in
            guard let quote = change.previousQuoteHash else { return nil }
            return (change.id, quote, change.previousNoteHash)
        }
        for snapshot in snapshots where !changedIDs.contains(snapshot.id) {
            if let quote = Self.exportedTextHash(snapshot.highlightText) {
                previous.append((snapshot.id, quote, Self.exportedTextHash(snapshot.noteText)))
            }
        }
        let count = highlights.count
        // Reserve exact quote/note pairs before considering a quote whose note has changed.
        for exactNote in [true, false] {
            for (id, quote, noteHash) in previous where highlights[id] == nil {
                guard let candidates = unclaimed[quote],
                      let index = candidates.firstIndex(where: { !exactNote || $0.note?.textHash == noteHash }) else { continue }
                highlights[id] = candidates[index]
                unclaimed[quote]?.remove(at: index)
                if unclaimed[quote]?.isEmpty == true { unclaimed.removeValue(forKey: quote) }
            }
        }
        // If the quote itself was rewritten in Notion, an unchanged, unique note can identify it.
        let unmatched = previous.filter { highlights[$0.0] == nil }
        let localNoteCounts = Dictionary(grouping: unmatched.compactMap { $0.2 }, by: { $0 }).mapValues(\.count)
        let editedQuotes = unclaimed.values.flatMap { $0 }.filter { $0.quote?.editedInNotion == true }
        let byNote = Dictionary(grouping: editedQuotes, by: { $0.note?.textHash })
        for (id, _, note) in unmatched {
            guard let note, localNoteCounts[note] == 1, let candidates = byNote[note], candidates.count == 1,
                  let match = candidates.first, let quote = match.quote else { continue }
            highlights[id] = match
            unclaimed[quote.textHash]?.removeAll { $0.quote?.blockID == quote.blockID }
            if unclaimed[quote.textHash]?.isEmpty == true { unclaimed.removeValue(forKey: quote.textHash) }
        }
        if unclaimed.values.contains(where: { $0.contains { $0.quote?.editedInNotion == true } }) {
            // A local edit on an unidentifiable old passage can export its new note at the page end.
            for change in changes where !change.deleted && change.previousQuoteHash != nil && highlights[change.id] == nil {
                highlights[change.id] = HighlightBlocks()
            }
        }
        return count != highlights.count
    }
}

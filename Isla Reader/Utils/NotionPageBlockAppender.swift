//
//  NotionPageBlockAppender.swift
//  LanRead
//

import Foundation

struct NotionHighlightReadingLocation: Equatable, Sendable {
    let chapterIndex: Int
    let pageIndex: Int
    let textOffset: Int?
}

struct NotionHighlightSnapshot: Equatable, Sendable {
    let id: UUID
    let highlightText: String
    let noteText: String?
    let chapter: String?
    let createdAt: Date
    let updatedAt: Date
    let readingLocation: NotionHighlightReadingLocation?
}

enum NotionPageBlockAppendError: LocalizedError, Equatable {
    case invalidPageID

    var errorDescription: String? {
        switch self {
        case .invalidPageID:
            return NSLocalizedString("notion.page.error.invalid_page_id", comment: "")
        }
    }
}

protocol NotionPageBlockAppendAPI {
    func integrationUserID() async throws -> String
    func updateBlockText(blockId: String, type: String, richText: JSONValue) async throws -> NotionObject
    func appendBlockChildren(blockId: String, children: [Block], after: String?) async throws -> NotionObject
    func listBlockChildren(blockId: String, startCursor: String?, pageSize: Int) async throws -> NotionObject
    func archiveBlock(blockId: String) async throws -> NotionObject
}

extension NotionAPIClient: NotionPageBlockAppendAPI {}

actor NotionPageBlockAppender {
    private static let maxAppendBatchSize = 100
    private static let maxPayloadBytes = 450_000
    static let notesHeading = "📝 Highlights & Notes"
    private static let unknownChapterHeadingKey = "highlight.list.unknown_chapter"

    private let notionClient: NotionPageBlockAppendAPI
    private var pageWaiters: [String: [CheckedContinuation<Void, Never>]] = [:]
    private let snapshotStore: NotionHighlightSnapshotStoring
    private let stateStore: NotionPageSyncStateStore
    private let highlightSortModeProvider: @Sendable () -> HighlightSortMode

    init(
        notionClient: NotionPageBlockAppendAPI = NotionAPIClient(),
        snapshotStore: NotionHighlightSnapshotStoring = CoreDataNotionHighlightSnapshotStore.shared,
        stateStore: NotionPageSyncStateStore = NotionPageSyncStateStore(),
        highlightSortModeProvider: @escaping @Sendable () -> HighlightSortMode = { AppSettings.currentHighlightSortMode() }
    ) {
        self.notionClient = notionClient
        self.snapshotStore = snapshotStore
        self.stateStore = stateStore
        self.highlightSortModeProvider = highlightSortModeProvider
    }

    func syncHighlightsAndNotes(for bookID: String, changes: [NotionHighlightChange]?, to pageID: String) async throws {
        let pageID = try normalizedPageID(pageID)
        // Actor methods can interleave at any network await. Transfer ownership to one waiter at a time.
        if pageWaiters[pageID] != nil {
            await withCheckedContinuation { pageWaiters[pageID, default: []].append($0) }
        } else {
            pageWaiters[pageID] = []
        }
        defer {
            if pageWaiters[pageID]?.isEmpty == false {
                pageWaiters[pageID]?.removeFirst().resume()
            } else {
                pageWaiters.removeValue(forKey: pageID)
            }
        }

        let changesByID = changes.map { Dictionary($0.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first }) }
        let changedIDs = changesByID.map { Set($0.keys) }
        var state: NotionPageSyncState
        var snapshots: [NotionHighlightSnapshot]
        let saved = try stateStore.load(pageID: pageID)
        if let saved {
            state = saved
            if let pending = state.pending {
                let remote = try await listChildren(of: pageID)
                if let ids = state.findPendingAppend(pending, in: remote) {
                    state.recordAppend(pending, ids: ids)
                } else {
                    state.pending = nil
                }
                try stateStore.save(state, pageID: pageID)
            }
            snapshots = try snapshotStore.fetchSnapshots(for: bookID, ids: state.needsBackfill ? nil : changedIDs)
        } else {
            snapshots = try snapshotStore.fetchSnapshots(for: bookID, ids: nil)
            let remote = try await listChildren(of: pageID)
            let botID = try await notionClient.integrationUserID()
            state = NotionPageSyncState.existingPage(remote, botID: botID)
        }
        let adopted = state.adoptLegacyBlocks(snapshots: snapshots, changes: changes ?? [])
        if saved == nil || adopted { try stateStore.save(state, pageID: pageID) }
        if saved == nil, !state.needsBackfill, let changedIDs {
            snapshots.removeAll { !changedIDs.contains($0.id) }
        }

        // A deletion event carries the local ID even after Core Data has removed the highlight.
        let liveIDs = Set(snapshots.map(\.id))
        for change in changes ?? [] where change.deleted && !liveIDs.contains(change.id) {
            try await removeHighlight(id: change.id, state: &state, pageID: pageID)
        }

        var newHighlights: [NotionHighlightSnapshot] = []
        for snapshot in snapshots {
            if state.highlights[snapshot.id] == nil {
                newHighlights.append(snapshot)
            } else {
                try await syncExisting(snapshot, change: changesByID?[snapshot.id], legacyTask: changes == nil, state: &state, pageID: pageID)
            }
        }
        try await appendNewHighlights(newHighlights, state: &state, pageID: pageID)
        if state.needsBackfill {
            state.needsBackfill = false
            try stateStore.save(state, pageID: pageID)
        }
    }

    private struct NewBlock {
        let block: Block
        var highlightID: UUID?
    }

    private func appendNewHighlights(
        _ snapshots: [NotionHighlightSnapshot], state: inout NotionPageSyncState, pageID: String
    ) async throws {
        guard !snapshots.isEmpty else { return }
        let sortMode = highlightSortModeProvider()
        var batch: [NewBlock] = []
        var bytes = 0
        var lastHeading = state.lastHeading
        var hasPrevious = !state.highlights.isEmpty
        for (index, snapshot) in snapshots.enumerated() {
            var group: [NewBlock] = []
            if index == 0 && !state.hasNotesHeading {
                group.append(NewBlock(block: Self.headingBlock(content: Self.notesHeading)))
                group.append(NewBlock(block: Self.dividerBlock()))
            } else if hasPrevious {
                group.append(NewBlock(block: Self.spacerBlock()))
            }
            let heading = sectionTitle(for: snapshot, mode: sortMode)
            if lastHeading != heading {
                group.append(NewBlock(block: Self.subheadingBlock(content: heading)))
                lastHeading = heading
            }
            group.append(NewBlock(block: snapshot.quoteBlock, highlightID: snapshot.id))
            if let note = snapshot.noteBlock {
                group.append(NewBlock(block: note, highlightID: snapshot.id))
            }
            // Keep the heading, quote and its note in the same request.
            let groupBytes = try JSONEncoder().encode(group.map(\.block)).count
            if !batch.isEmpty && (batch.count + group.count > Self.maxAppendBatchSize || bytes + groupBytes > Self.maxPayloadBytes) {
                try await append(batch, after: nil, state: &state, pageID: pageID)
                batch.removeAll(keepingCapacity: true)
                bytes = 0
            }
            batch.append(contentsOf: group)
            bytes += groupBytes
            hasPrevious = true
        }
        try await append(batch, after: nil, state: &state, pageID: pageID)
    }

    private func append(_ blocks: [NewBlock], after: String?, state: inout NotionPageSyncState, pageID: String) async throws {
        let pending = NotionPageSyncState.PendingAppend(
            items: try blocks.map { try .init(block: $0.block, highlightID: $0.highlightID) },
            anchorID: after ?? state.lastBlockID,
            atEnd: after == nil
        )
        state.pending = pending
        try stateStore.save(state, pageID: pageID)
        let result = try await notionClient.appendBlockChildren(blockId: pageID, children: blocks.map(\.block), after: after)
        guard let results = result["results"]?.arrayValue, results.count >= blocks.count else {
            throw NotionAPIError.invalidPayload
        }
        // An insertion after a quote can return the new blocks followed by existing siblings.
        let includesSiblings = results.count > blocks.count
        guard !includesSiblings || after != nil else { throw NotionAPIError.invalidPayload }
        let ids = try zip(pending.items, results).map { item, result -> String in
            guard let block = result.objectValue, let id = block["id"]?.stringValue, !id.isEmpty,
                  !includesSiblings || item.matches(block) else { throw NotionAPIError.invalidPayload }
            return id
        }
        guard Set(ids).count == ids.count else { throw NotionAPIError.invalidPayload }
        state.recordAppend(pending, ids: ids)
        try stateStore.save(state, pageID: pageID)
    }

    private func syncExisting(
        _ snapshot: NotionHighlightSnapshot, change: NotionHighlightChange?, legacyTask: Bool,
        state: inout NotionPageSyncState, pageID: String
    ) async throws {
        let id = snapshot.id
        let quoteChanged = change?.previousQuoteHash.map { $0 != NotionPageSyncState.exportedTextHash(snapshot.highlightText) } ?? false
        if let quote = state.highlights[id]?.quote {
            if quote.awaitingConfirmation || quoteChanged || (legacyTask && !quote.editedInNotion) {
                try await updateText(snapshot.quoteBlock, for: id, receipt: quote, state: &state, pageID: pageID)
            }
        } else if quoteChanged {
            try await append([NewBlock(block: snapshot.quoteBlock, highlightID: id)], after: nil, state: &state, pageID: pageID)
        }

        let note = state.highlights[id]?.note
        let noteChanged = change != nil && change?.previousNoteHash != NotionPageSyncState.exportedTextHash(snapshot.noteText)
        let needsNote = state.needsBackfill && note == nil && snapshot.noteText != nil
        guard noteChanged || needsNote || note?.awaitingConfirmation == true ||
                (legacyTask && note?.editedInNotion != true) else { return }
        switch (snapshot.noteBlock, note) {
        case let (block?, nil):
            let anchor = state.highlights[id]?.quote?.blockID
            let blocks = [NewBlock(block: block, highlightID: id)]
            do {
                try await append(blocks, after: anchor, state: &state, pageID: pageID)
            } catch let error as NotionAPIError {
                guard let anchor, try await blockIsMissing(anchor, on: pageID, after: error) else { throw error }
                // The reader removed or moved the quote in Notion. The new note can still be appended.
                try await append(blocks, after: nil, state: &state, pageID: pageID)
            }
        case let (block?, receipt?):
            try await updateText(block, for: id, receipt: receipt, state: &state, pageID: pageID)
        case let (nil, receipt?) where noteChanged || receipt.awaitingConfirmation:
            state.highlights[id]?.note?.awaitingConfirmation = true
            try stateStore.save(state, pageID: pageID)
            try await archive(receipt)
            state.highlights[id]?.note = nil
            try stateStore.save(state, pageID: pageID)
        default:
            break
        }
    }

    private func updateText(
        _ block: Block, for id: UUID, receipt: NotionPageSyncState.Receipt,
        state: inout NotionPageSyncState, pageID: String
    ) async throws {
        let hash = NotionPageSyncState.hash(NotionPageSyncState.text(of: block))
        guard hash != receipt.textHash || receipt.awaitingConfirmation else { return }
        guard let type = block["type"]?.stringValue,
              let richText = block[type]?.objectValue?["rich_text"] else { throw NotionAPIError.invalidPayload }
        let field: WritableKeyPath<NotionPageSyncState.HighlightBlocks, NotionPageSyncState.Receipt?> =
            type == "quote" ? \.quote : \.note
        state.highlights[id]?[keyPath: field]?.awaitingConfirmation = true
        try stateStore.save(state, pageID: pageID)
        do {
            _ = try await notionClient.updateBlockText(blockId: receipt.blockID, type: type, richText: richText)
        } catch let error as NotionAPIError {
            guard try await blockIsMissing(receipt.blockID, on: pageID, after: error) else { throw error }
            try await append([NewBlock(block: block, highlightID: id)], after: nil, state: &state, pageID: pageID)
            return
        }
        state.highlights[id]?[keyPath: field] = .init(blockID: receipt.blockID, textHash: hash)
        try stateStore.save(state, pageID: pageID)
    }

    private func blockIsMissing(_ id: String, on pageID: String, after error: NotionAPIError) async throws -> Bool {
        guard case let .serverError(status, _) = error, status == 400 || status == 404 else { return false }
        let blocks = try await listChildren(of: pageID)
        return !blocks.contains { $0["id"]?.stringValue == id }
    }

    private func removeHighlight(id: UUID, state: inout NotionPageSyncState, pageID: String) async throws {
        guard let blocks = state.highlights[id] else { return }
        state.highlights[id]?.quote?.awaitingConfirmation = true
        state.highlights[id]?.note?.awaitingConfirmation = true
        try stateStore.save(state, pageID: pageID)
        if let note = blocks.note { try await archive(note) }
        if let quote = blocks.quote { try await archive(quote) }
        state.highlights.removeValue(forKey: id)
        try stateStore.save(state, pageID: pageID)
    }

    private func archive(_ receipt: NotionPageSyncState.Receipt) async throws {
        do {
            _ = try await notionClient.archiveBlock(blockId: receipt.blockID)
        } catch NotionAPIError.serverError(let status, let message) {
            let reason = message?.lowercased() ?? ""
            if status == 404 || (status == 400 && reason.contains("archived") && !reason.contains("ancestor")) { return }
            throw NotionAPIError.serverError(statusCode: status, message: message)
        }
    }

    private func listChildren(of pageID: String) async throws -> [Block] {
        var blocks: [Block] = []
        var cursor: String?
        var seen = Set<String>()
        repeat {
            let page = try await notionClient.listBlockChildren(blockId: pageID, startCursor: cursor, pageSize: Self.maxAppendBatchSize)
            guard let results = page["results"]?.arrayValue, let hasMore = page["has_more"]?.boolValue else {
                throw NotionAPIError.invalidPayload
            }
            for element in results {
                guard let block = element.objectValue, let id = block["id"]?.stringValue, !id.isEmpty else {
                    throw NotionAPIError.invalidPayload
                }
                blocks.append(block)
            }
            if !hasMore { break }
            guard let next = page["next_cursor"]?.stringValue, !next.isEmpty, seen.insert(next).inserted else {
                throw NotionAPIError.invalidPayload
            }
            cursor = next
        } while true
        return blocks
    }

    private static func headingBlock(content: String) -> Block {
        [
            "object": .string("block"),
            "type": .string("heading_1"),
            "heading_1": .object([
                "rich_text": richTextArray(content: content)
            ])
        ]
    }

    private static func subheadingBlock(content: String) -> Block {
        [
            "object": .string("block"),
            "type": .string("heading_2"),
            "heading_2": .object([
                "rich_text": richTextArray(content: content)
            ])
        ]
    }

    private static func dividerBlock() -> Block {
        [
            "object": .string("block"),
            "type": .string("divider"),
            "divider": .object([:])
        ]
    }

    private static func spacerBlock() -> Block {
        [
            "object": .string("block"),
            "type": .string("paragraph"),
            "paragraph": .object([
                "rich_text": .array([])
            ])
        ]
    }

    private static func richTextArray(content: String) -> JSONValue {
        .array([
            .object([
                "type": .string("text"),
                "text": .object([
                    "content": .string(content)
                ])
            ])
        ])
    }

    private func normalizedPageID(_ rawPageID: String) throws -> String {
        let pageID = rawPageID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !pageID.isEmpty else {
            throw NotionPageBlockAppendError.invalidPageID
        }
        return pageID
    }

    private func normalize(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private func sectionTitle(for snapshot: NotionHighlightSnapshot, mode: HighlightSortMode) -> String {
        switch mode {
        case .chapter:
            return BlockBuilder.normalizedContent(normalize(snapshot.chapter) ?? NSLocalizedString(Self.unknownChapterHeadingKey, comment: ""))
        case .modifiedTime:
            return DateFormatter.localizedString(from: snapshot.updatedAt, dateStyle: .medium, timeStyle: .none)
        }
    }
}

extension NotionHighlightSnapshot {
    var quoteBlock: Block {
        BlockBuilder.quoteBlock(content: highlightText)
    }

    var noteBlock: Block? {
        guard let note = noteText?.trimmingCharacters(in: .whitespacesAndNewlines), !note.isEmpty else { return nil }
        return BlockBuilder.calloutBlock(content: note)
    }
}

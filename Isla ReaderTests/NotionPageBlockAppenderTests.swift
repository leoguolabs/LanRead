//
//  NotionPageBlockAppenderTests.swift
//  LanReadTests
//

import Foundation
import Testing
@testable import LanRead

struct NotionPageBlockAppenderTests {
    @Test
    func addingToLegacyPagePreservesUserBlocksAndRepeatedPassagesAcrossPages() async throws {
        let old = highlight("Repeat", note: "Original note")
        let added = highlight("Repeat", note: "A different note")
        var original = [remoteBlock("heading_1", "📝 Highlights & Notes"), remoteBlock("divider")]
        original += (0..<100).map { remoteBlock("paragraph", "My paragraph \($0)", author: "user") }
        original += [remoteBlock("heading_2", "Chapter 1"), remoteBlock("quote", "Repeat"),
                     remoteBlock("callout", "Original note"), remoteBlock("quote", "Repeat", author: "user")]
        let api = InMemoryNotionPageAPI(blocks: original)
        let disk = temporaryStore()
        defer { try? disk.clear() }
        let appender = makeAppender([added, old], api, disk)

        try await appender.syncHighlightsAndNotes(for: "book", changes: [insertion(added)], to: "page")
        try await appender.syncHighlightsAndNotes(for: "book", changes: [insertion(added)], to: "page")

        let blocks = await api.blocks
        #expect(Array(blocks.prefix(original.count)) == original)
        #expect(blocks.dropFirst(original.count).compactMap { $0["type"]?.stringValue } == ["paragraph", "quote", "callout"])
        #expect(await api.appends.count == 1)
        #expect(await api.listCalls == 2)
        #expect(await api.updates.isEmpty)
        #expect(await api.archives.isEmpty)
        let state = try #require(try disk.load(pageID: "page"))
        #expect(state.highlights[old.id]?.quote?.blockID == original[103]["id"]?.stringValue)
        #expect(state.highlights[old.id]?.quote?.blockID != state.highlights[added.id]?.quote?.blockID)
    }

    @Test
    func newPageBackfillsAndNotesUseOnlyTheirOwnBlockIDs() async throws {
        let first = highlight("First")
        let second = highlight("Second", note: "Second note", chapter: "Chapter 2")
        let header = [remoteBlock("heading_1", "📝 Notes"), remoteBlock("divider")]
        let api = InMemoryNotionPageAPI(blocks: header)
        let disk = temporaryStore()
        defer { try? disk.clear() }

        try await makeAppender([first, second], api, disk).syncHighlightsAndNotes(for: "book", changes: [insertion(second)], to: "page")
        let initial = await api.blocks
        #expect(initial.map { $0["type"]?.stringValue } == ["heading_1", "divider", "heading_2", "quote", "paragraph", "heading_2", "quote", "callout"])
        let firstQuoteID = try #require(initial[3]["id"]?.stringValue)
        let secondQuoteID = try #require(initial[6]["id"]?.stringValue)
        let secondNoteID = try #require(initial[7]["id"]?.stringValue)

        let manual = remoteBlock("paragraph", "My commentary", author: "user")
        await api.addUserBlock(manual)
        await api.editInNotion(id: firstQuoteID, text: "Personal wording")
        let noted = highlight("First", note: "Added later", id: first.id)
        try await makeAppender([noted, second], api, disk).syncHighlightsAndNotes(for: "book", changes: [change(first)], to: "page")
        let noteAppend = try #require(await api.appends.last)
        #expect(noteAppend.after == firstQuoteID)
        #expect(noteAppend.children.map { $0["type"] } == [.string("callout")])
        let noteID = try #require(await api.blocks[4]["id"]?.stringValue)
        let revised = highlight("First", note: "Revised", id: first.id)
        try await makeAppender([revised, second], api, disk).syncHighlightsAndNotes(for: "book", changes: [change(noted)], to: "page")
        #expect(await api.updates == [noteID])
        #expect(await api.text(id: firstQuoteID) == "Personal wording")
        #expect(await api.text(id: noteID) == "Revised")
        try await makeAppender([first], api, disk).syncHighlightsAndNotes(for: "book", changes: [change(revised)], to: "page")
        #expect(await api.archives == [noteID])
        try await makeAppender([first], api, disk).syncHighlightsAndNotes(for: "book", changes: [change(second, deleted: true)], to: "page")
        #expect(await api.archives == [noteID, secondNoteID, secondQuoteID])
        #expect(await api.blocks.contains(manual))
        #expect(await api.listCalls == 1)
    }

    @Test
    func insertionReceiptTracksOnlyTheNewNoteWhenNotionAlsoReturnsFollowingSiblings() async throws {
        let original = highlight("Already exported")
        let noted = highlight("Already exported", note: "Later note", id: original.id)
        let following = remoteBlock("paragraph", "Following sibling", author: "user")
        let api = InMemoryNotionPageAPI()
        let disk = temporaryStore()
        defer { try? disk.clear() }
        try await makeAppender([original], api, disk).syncHighlightsAndNotes(for: "book", changes: nil, to: "page")
        await api.addUserBlock(following)
        let appender = makeAppender([noted], api, disk)
        try await appender.syncHighlightsAndNotes(for: "book", changes: [change(original)], to: "page")
        try await appender.syncHighlightsAndNotes(for: "book", changes: [change(original)], to: "page")

        let remote = await api.blocks
        let note = try #require(remote.first { $0["type"] == .string("callout") })
        let state = try #require(try disk.load(pageID: "page"))
        #expect(state.pending == nil)
        #expect(state.highlights[original.id]?.note?.blockID == note["id"]?.stringValue)
        #expect(remote.last == following)
        #expect(await api.appends.count == 2)
    }

    @Test
    func legacyMigrationUsesPreviousTextAndSkipsHumanAuthoredLookalikes() async throws {
        let was = highlight("Quote", note: "Old note")
        let revised = highlight("Changed quote", note: "Edited note", id: was.id)
        let mine = [remoteBlock("quote", "Quote", author: "user"), remoteBlock("callout", "Old note", author: "user")]
        let previous = [remoteBlock("quote", "Quote"), remoteBlock("callout", "Old note")]
        let api = InMemoryNotionPageAPI(blocks: [remoteBlock("heading_1", "📝 Highlights & Notes")] + mine + previous)
        let disk = temporaryStore()
        defer { try? disk.clear() }
        try await makeAppender([revised], api, disk).syncHighlightsAndNotes(for: "book", changes: [change(was)], to: "page")
        #expect(await api.updates == previous.compactMap { $0["id"]?.stringValue })
        #expect(await api.appends.isEmpty)
        #expect(await api.blocks.filter { mine.contains($0) } == mine)
    }

    @Test
    func retryAfterLostAppendResponseRecoversIDsAndFinishesRemainingBatches() async throws {
        let api = InMemoryNotionPageAPI(failAfterWritingBatch: 2)
        let disk = temporaryStore()
        defer { try? disk.clear() }
        let longText = String(repeating: "页", count: 1950)
        let snapshots = (0..<125).map { index in
            highlight("\(index) " + longText, note: longText)
        }
        await #expect(throws: NotionAPIError.transportFailure("lost response")) {
            try await makeAppender(snapshots, api, disk).syncHighlightsAndNotes(for: "book", changes: nil, to: "page")
        }
        #expect(try disk.load(pageID: "page")?.pending != nil)
        // Use a new appender and reload the actual file, like relaunching the app.
        try await makeAppender(snapshots, api, disk).syncHighlightsAndNotes(for: "book", changes: nil, to: "page")
        let calls = await api.appends
        #expect(calls.count > 2)
        for call in calls {
            #expect(call.children.count <= 100)
            let body = try JSONEncoder().encode(["children": call.children])
            #expect(body.count <= 500_000)
        }
        let blocks = await api.blocks
        #expect(blocks.filter { $0["type"] == .string("quote") }.map(NotionPageSyncState.text(of:)) == snapshots.map(\.highlightText))
        #expect(blocks.filter { $0["type"] == .string("callout") }.count == snapshots.count)
        #expect(blocks.filter { $0["type"] == .string("heading_1") }.count == 1)
        #expect(blocks.filter { $0["type"] == .string("heading_2") }.count == 1)
        #expect(try disk.load(pageID: "page")?.highlights.count == snapshots.count)
        #expect(await api.listCalls > 1)
        #expect(await api.archives.isEmpty)
    }

    @Test
    func pendingOfflineEditsAndDeletionsCanClaimTheirLegacyBlocksLater() async throws {
        let original = highlight("Original")
        let removed = highlight("Removed")
        let revised = highlight("Revised", id: original.id)
        let newlyAdded = highlight("New")
        let oldBlocks = [remoteBlock("quote", "Original"), remoteBlock("quote", "Removed")]
        let api = InMemoryNotionPageAPI(blocks: [remoteBlock("heading_1", "📝 Highlights & Notes")] + oldBlocks)
        let disk = temporaryStore()
        defer { try? disk.clear() }
        let appender = makeAppender([newlyAdded, revised], api, disk)
        try await appender.syncHighlightsAndNotes(for: "book", changes: [insertion(newlyAdded)], to: "page")
        #expect(await api.updates.isEmpty)
        #expect(await api.archives.isEmpty)
        try await appender.syncHighlightsAndNotes(for: "book", changes: [change(original), change(removed, deleted: true)], to: "page")
        let originalID = try #require(oldBlocks[0]["id"]?.stringValue)
        let removedID = try #require(oldBlocks[1]["id"]?.stringValue)
        #expect(await api.updates == [originalID])
        #expect(await api.archives == [removedID])
        #expect(await api.appends.count == 1)
        #expect(await api.listCalls == 1)
    }

    @Test
    func anOldBookOnlyTaskPreservesANoteEditedInNotion() async throws {
        let original = highlight("Quote", note: "From LanRead")
        let callout = remoteBlock("callout", "From LanRead")
        let api = InMemoryNotionPageAPI(blocks: [remoteBlock("quote", "Quote"), callout])
        let noteID = try #require(callout["id"]?.stringValue)
        await api.editInNotion(id: noteID, text: "My correction in Notion")
        let disk = temporaryStore()
        defer { try? disk.clear() }
        try await makeAppender([original], api, disk).syncHighlightsAndNotes(for: "book", changes: nil, to: "page")
        #expect(await api.updates.isEmpty)
        #expect(await api.appends.isEmpty)
        #expect(await api.text(id: noteID) == "My correction in Notion")
    }

    @Test
    func addingANoteToAnUnrecognizableLegacyQuoteOnlyAppendsTheNote() async throws {
        let original = highlight("Original quote")
        let noted = highlight("Original quote", note: "New note", id: original.id)
        let old = remoteBlock("quote", "Original quote")
        let api = InMemoryNotionPageAPI(blocks: [old])
        let id = try #require(old["id"]?.stringValue)
        await api.editInNotion(id: id, text: "I rewrote this passage")
        let disk = temporaryStore()
        defer { try? disk.clear() }
        let appender = makeAppender([noted], api, disk)
        try await appender.syncHighlightsAndNotes(for: "book", changes: [change(original)], to: "page")
        try await appender.syncHighlightsAndNotes(for: "book", changes: [change(original)], to: "page")
        #expect(await api.blocks.map(NotionPageSyncState.text(of:)) == ["I rewrote this passage", "New note"])
        #expect(await api.appends.count == 1)
        #expect(await api.updates.isEmpty)
    }

    @Test
    func aLegacyQuoteEditedInNotionCanBeIdentifiedByItsNoteAcrossAUserParagraph() async throws {
        let original = highlight("Exported quote", note: "Identifying note")
        let quote = remoteBlock("quote", "Exported quote")
        let note = remoteBlock("callout", "Identifying note")
        let custom = remoteBlock("paragraph", "My paragraph", author: "user")
        let api = InMemoryNotionPageAPI(blocks: [quote, custom, note])
        let id = try #require(quote["id"]?.stringValue)
        await api.editInNotion(id: id, text: "My revised quote")
        let disk = temporaryStore()
        defer { try? disk.clear() }
        try await makeAppender([original], api, disk).syncHighlightsAndNotes(for: "book", changes: nil, to: "page")
        #expect(await api.appends.isEmpty)
        #expect(await api.updates.isEmpty)
        #expect(try disk.load(pageID: "page")?.highlights[original.id]?.quote?.blockID == id)
    }

    @Test
    func simultaneousSavesAppendOnceAndANewNoteSurvivesARemovedQuote() async throws {
        let original = highlight("To sync")
        let api = InMemoryNotionPageAPI()
        let disk = temporaryStore()
        defer { try? disk.clear() }
        let appender = makeAppender([original], api, disk)
        async let first: Void = appender.syncHighlightsAndNotes(for: "book", changes: [insertion(original)], to: "page")
        async let second: Void = appender.syncHighlightsAndNotes(for: "book", changes: [insertion(original)], to: "page")
        _ = try await (first, second)
        #expect(await api.appends.count == 1)
        let state = try #require(try disk.load(pageID: "page"))
        let quoteID = try #require(state.highlights[original.id]?.quote?.blockID)
        await api.removeInNotion(id: quoteID)
        let noted = highlight("To sync", note: "New note", id: original.id)
        try await makeAppender([noted], api, disk).syncHighlightsAndNotes(for: "book", changes: [change(original)], to: "page")
        #expect(await api.blocks.last.map(NotionPageSyncState.text(of:)) == "New note")
        #expect(await api.appends.count == 2)
        #expect(await api.archives.isEmpty)
    }

    @Test
    func retryCompletesAPartialFirstExportWithoutRepeatingTheQuote() async throws {
        let original = highlight("First", note: "Missing note")
        let other = highlight("Second")
        // Heading, divider, chapter and quote reach Notion before the call fails.
        let api = InMemoryNotionPageAPI(commitPrefixOnce: 4)
        let disk = temporaryStore()
        defer { try? disk.clear() }
        let appender = makeAppender([original, other], api, disk)
        await #expect(throws: NotionAPIError.transportFailure("lost response")) {
            try await appender.syncHighlightsAndNotes(for: "book", changes: [insertion(other)], to: "page")
        }
        try await appender.syncHighlightsAndNotes(for: "book", changes: [insertion(other)], to: "page")
        let items = await api.blocks.filter { ["quote", "callout"].contains($0["type"]?.stringValue ?? "") }
        #expect(items.map(NotionPageSyncState.text(of:)) == ["First", "Missing note", "Second"])
    }

    @Test
    func retryUsesTheLatestLocalTextIfAnEditWasUndoneWhileOffline() async throws {
        let original = highlight("Quote", note: "Original")
        let edited = highlight("Quote", note: "Changed", id: original.id)
        let api = InMemoryNotionPageAPI()
        let disk = temporaryStore()
        defer { try? disk.clear() }
        try await makeAppender([original], api, disk).syncHighlightsAndNotes(for: "book", changes: nil, to: "page")
        await api.loseNextUpdateResponse()
        await #expect(throws: NotionAPIError.transportFailure("lost response")) {
            try await makeAppender([edited], api, disk).syncHighlightsAndNotes(for: "book", changes: [change(original)], to: "page")
        }
        try await makeAppender([original], api, disk).syncHighlightsAndNotes(for: "book", changes: [change(original)], to: "page")
        let notes = await api.blocks.filter { $0["type"] == .string("callout") }
        #expect(notes.map(NotionPageSyncState.text(of:)) == ["Original"])
        #expect(await api.appends.count == 1)
    }

    @Test
    func incompleteRemoteListingMakesNoWrites() async throws {
        let api = InMemoryNotionPageAPI(invalidCursor: true)
        let disk = temporaryStore()
        defer { try? disk.clear() }
        await #expect(throws: NotionAPIError.invalidPayload) {
            try await makeAppender([highlight("New")], api, disk).syncHighlightsAndNotes(for: "book", changes: nil, to: "page")
        }
        #expect(await api.appends.isEmpty)
        #expect(try disk.load(pageID: "page") == nil)
    }

    @Test
    func groupsAppendedHighlightsByDateAndSkipsEmptyOrRepeatedSync() async throws {
        let first = highlight("A", time: 1_700_000_000)
        let sameDay = highlight("B", time: 1_700_000_100)
        let nextDay = highlight("C", time: 1_700_100_000)
        let api = InMemoryNotionPageAPI()
        let disk = temporaryStore()
        defer { try? disk.clear() }
        let appender = makeAppender([first, sameDay, nextDay], api, disk, mode: .modifiedTime)
        try await appender.syncHighlightsAndNotes(for: "book", changes: nil, to: "page")
        let headings = await api.blocks.filter { $0["type"] == .string("heading_2") }.map(NotionPageSyncState.text(of:))
        #expect(headings.count == 2)
        #expect(Set(headings).count == 2)
        try await appender.syncHighlightsAndNotes(for: "book", changes: nil, to: "page")
        try await makeAppender([], api, disk).syncHighlightsAndNotes(for: "book", changes: nil, to: "page")
        #expect(await api.appends.count == 1)
        #expect(await api.updates.isEmpty)
        #expect(await api.archives.isEmpty)
    }

    @Test
    func rejectsEmptyPageBeforeCallingNotion() async throws {
        let api = InMemoryNotionPageAPI()
        let disk = temporaryStore()
        defer { try? disk.clear() }
        await #expect(throws: NotionPageBlockAppendError.invalidPageID) {
            try await makeAppender([], api, disk).syncHighlightsAndNotes(for: "book", changes: nil, to: "  ")
        }
        #expect(await api.listCalls == 0)
    }
}

private func highlight(
    _ text: String, note: String? = nil, chapter: String = "Chapter 1",
    id: UUID = UUID(), time: TimeInterval = 1_700_000_000
) -> NotionHighlightSnapshot {
    let date = Date(timeIntervalSince1970: time)
    return NotionHighlightSnapshot(
        id: id, highlightText: text, noteText: note, chapter: chapter,
        createdAt: date, updatedAt: date, readingLocation: nil
    )
}

private func change(_ previous: NotionHighlightSnapshot, deleted: Bool = false) -> NotionHighlightChange {
    NotionHighlightChange(id: previous.id, previousText: previous.highlightText, previousNote: previous.noteText, deleted: deleted)
}

private func insertion(_ snapshot: NotionHighlightSnapshot) -> NotionHighlightChange {
    NotionHighlightChange(id: snapshot.id, previousText: nil, previousNote: nil, deleted: false)
}

private func remoteBlock(_ type: String, _ text: String = "", author: String = "bot") -> Block {
    var body: NotionObject = ["rich_text": .array([.object(["plain_text": .string(text)])])]
    if type == "callout" { body["icon"] = .object(["type": .string("emoji"), "emoji": .string("💡")]) }
    return ["id": .string(UUID().uuidString), "type": .string(type), type: .object(body), "created_by": .object(["id": .string(author)])]
}

private func temporaryStore() -> NotionPageSyncStateStore {
    NotionPageSyncStateStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
}

private struct SnapshotStore: NotionHighlightSnapshotStoring {
    let snapshots: [NotionHighlightSnapshot]
    func fetchSnapshots(for bookID: String, ids: Set<UUID>?) throws -> [NotionHighlightSnapshot] {
        guard let ids else { return snapshots }
        return snapshots.filter { ids.contains($0.id) }
    }
}

private func makeAppender(
    _ snapshots: [NotionHighlightSnapshot], _ api: InMemoryNotionPageAPI, _ disk: NotionPageSyncStateStore,
    mode: HighlightSortMode = .chapter
) -> NotionPageBlockAppender {
    NotionPageBlockAppender(
        notionClient: api, snapshotStore: SnapshotStore(snapshots: snapshots), stateStore: disk,
        highlightSortModeProvider: { mode }
    )
}

actor InMemoryNotionPageAPI: NotionPageBlockAppendAPI {
    struct Append {
        let children: [Block]
        let after: String?
    }
    var blocks: [Block]
    var appends: [Append] = []
    var archives: [String] = []
    var updates: [String] = []
    var listCalls = 0
    let failAfterWritingBatch: Int?
    let invalidCursor: Bool
    private var commitPrefixOnce: Int?
    private var failAfterUpdate = false

    init(blocks: [Block] = [], failAfterWritingBatch: Int? = nil, invalidCursor: Bool = false, commitPrefixOnce: Int? = nil) {
        self.blocks = blocks
        self.failAfterWritingBatch = failAfterWritingBatch
        self.invalidCursor = invalidCursor
        self.commitPrefixOnce = commitPrefixOnce
    }

    func loseNextUpdateResponse() { failAfterUpdate = true }
    func integrationUserID() -> String { "bot" }
    func addUserBlock(_ block: Block) { blocks.append(block) }
    func removeInNotion(id: String) { blocks.removeAll { $0["id"] == .string(id) } }
    func text(id: String) -> String? {
        blocks.first { $0["id"] == .string(id) }.map(NotionPageSyncState.text(of:))
    }
    func editInNotion(id: String, text: String) {
        guard let index = blocks.firstIndex(where: { $0["id"] == .string(id) }),
              let type = blocks[index]["type"]?.stringValue else { return }
        var body = blocks[index][type]?.objectValue ?? [:]
        body["rich_text"] = .array([.object(["plain_text": .string(text)])])
        blocks[index][type] = .object(body)
        blocks[index]["last_edited_by"] = .object(["id": .string("user")])
    }

    func listBlockChildren(blockId: String, startCursor: String?, pageSize: Int) -> NotionObject {
        listCalls += 1
        let first = startCursor.flatMap(Int.init) ?? 0
        let end = min(first + pageSize, blocks.count)
        return ["results": .array(blocks[first..<end].map(JSONValue.object)), "has_more": .bool(invalidCursor || end < blocks.count),
                "next_cursor": end < blocks.count ? .string(String(end)) : .null]
    }

    func appendBlockChildren(blockId: String, children: [Block], after: String?) throws -> NotionObject {
        let newBlocks: [Block] = children.map { block in
            var remote = block
            remote["id"] = .string(UUID().uuidString)
            remote["created_by"] = .object(["id": .string("bot")])
            return remote
        }
        if let limit = commitPrefixOnce {
            commitPrefixOnce = nil
            blocks.append(contentsOf: newBlocks.prefix(limit))
            throw NotionAPIError.transportFailure("lost response")
        }
        var returnedBlocks = newBlocks
        if let after {
            guard let index = blocks.firstIndex(where: { $0["id"] == .string(after) }) else {
                throw NotionAPIError.serverError(statusCode: 400, message: "Invalid after block")
            }
            blocks.insert(contentsOf: newBlocks, at: index + 1)
            returnedBlocks = Array(blocks[(index + 1)...])
        } else {
            blocks.append(contentsOf: newBlocks)
        }
        appends.append(Append(children: children, after: after))
        if appends.count == failAfterWritingBatch { throw NotionAPIError.transportFailure("lost response") }
        return ["results": .array(returnedBlocks.map(JSONValue.object))]
    }

    func archiveBlock(blockId: String) -> NotionObject {
        archives.append(blockId)
        blocks.removeAll { $0["id"] == .string(blockId) }
        return [:]
    }

    func updateBlockText(blockId: String, type: String, richText: JSONValue) throws -> NotionObject {
        guard let index = blocks.firstIndex(where: { $0["id"] == .string(blockId) }) else {
            throw NotionAPIError.serverError(statusCode: 404, message: "Block not found")
        }
        var body = blocks[index][type]?.objectValue ?? [:]
        body["rich_text"] = richText
        blocks[index][type] = .object(body)
        updates.append(blockId)
        if failAfterUpdate {
            failAfterUpdate = false
            throw NotionAPIError.transportFailure("lost response")
        }
        return [:]
    }
}

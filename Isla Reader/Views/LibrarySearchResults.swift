import CoreData
import SwiftUI

struct LibraryPassageSelection: Identifiable {
    let passage: ReadingPassage
    let term: String
    var id: ReadingPassage.ID { passage.id }
}

struct LibrarySearchResults<Grid: View>: View {
    let term: String
    let books: [NSManagedObjectID]
    let hasBookHits: Bool
    let reset: () -> Void
    @Binding var selection: LibraryPassageSelection?
    @ViewBuilder let bookGrid: () -> Grid

    @Environment(\.managedObjectContext) private var context
    @State private var bodyQuery: String?
    @State private var revision = 0
    @State private var started: Request?
    @State private var completed: Request?
    @State private var results: LocalReadingSearch.Results?

    private struct Request: Equatable {
        let term: String
        let books: [NSManagedObjectID]
        let language: AppLanguage
        let includeBody: Bool
        let revision: Int
    }

    var body: some View {
        let request = Request(term: term, books: books, language: AppSettings.shared.language.resolved(),
                              includeBody: bodyQuery == term, revision: revision)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                if !books.isEmpty && !request.includeBody {
                    Button { bodyQuery = term } label: {
                        Label("passage.search_body", systemImage: "text.magnifyingglass")
                            .font(.subheadline.weight(.medium))
                            .frame(minHeight: 44)
                    }
                    .padding(.horizontal)
                    .accessibilityIdentifier("library.search.body")
                }
                if hasBookHits {
                    bookGrid()
                }
                if completed != request {
                    if started == request {
                        Text(request.includeBody ? LocalizedStringKey("passage.searching_body") : LocalizedStringKey("common.loading"))
                            .font(.callout)
                            .foregroundStyle(LanReadColors.secondary)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .accessibilityIdentifier("library.search.loading")
                    }
                } else if let results {
                    if results.isEmpty && !hasBookHits {
                        EmptyLibraryView(isFiltered: true, onAction: reset)
                            .frame(maxWidth: .infinity)
                    }
                    section("passage.highlights", id: "highlight", rows: results.highlights)
                    section("passage.notes", id: "note", rows: results.notes)
                    section("passage.guides", id: "guide", rows: results.guides)
                    section("passage.chapters", id: "chapter", rows: results.chapters)
                    if request.includeBody && results.chapters.isEmpty && (!results.isEmpty || hasBookHits) {
                        Text("passage.no_body_matches").font(.callout)
                            .foregroundStyle(LanReadColors.secondary).padding()
                    }
                } else {
                    Button("skimming.retry") { revision += 1 }
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
            }
            .padding(.bottom, 30)
        }
        .id(term)
        .privacySensitive()
        .scrollDismissesKeyboard(.immediately)
        .onChange(of: term) { _ in bodyQuery = nil }
        .onReceive(NotificationCenter.default.publisher(for: .NSManagedObjectContextDidSave, object: context)) { save in
            let entities = [NSUpdatedObjectsKey, NSDeletedObjectsKey, NSInsertedObjectsKey]
            if entities.contains(where: { key in
                let changes = save.userInfo?[key] as? Set<NSManagedObject>
                return changes?.contains { $0 is Highlight || $0 is Annotation || $0 is Book } == true
            }) {
                revision += 1
            }
        }
        .task(id: request) {
            do {
                if !request.includeBody {
                    try await Task.sleep(nanoseconds: 180_000_000)
                }
                try Task.checkCancellation()
                guard let coordinator = context.persistentStoreCoordinator else {
                    results = nil
                    completed = request
                    return
                }
                started = request
                let matches = try await LocalReadingSearch.search(
                    request.term, books: request.books, language: request.language,
                    includeBody: request.includeBody, coordinator: coordinator
                )
                try Task.checkCancellation()
                results = matches
            } catch {
                guard !Task.isCancelled else { return }
                DebugLogger.warning("LibrarySearchResults: local search failed (\((error as NSError).code))")
                results = nil
            }
            completed = request
        }
    }

    @ViewBuilder
    private func section(_ title: LocalizedStringKey, id: String, rows: [ReadingPassage]) -> some View {
        if !rows.isEmpty {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.headline)
                Text(rows.count, format: .number).font(.subheadline.monospacedDigit())
                    .foregroundStyle(LanReadColors.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal)
            .padding(.top)
            ForEach(rows) { passage in
                Button { selection = LibraryPassageSelection(passage: passage, term: term) } label: {
                    ReadingPassageRow(passage: passage, term: term)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("library.search." + id)
                .padding(.horizontal)
                Divider().padding(.leading)
            }
        }
    }
}

import SwiftUI
import CoreData

struct PassageExcerpt: View {
    let text: String
    let term: String

    var body: some View {
        if !term.isEmpty, let match = text.range(of: term, options: ReadingPassage.matchOptions) {
            Text(verbatim: String(text[..<match.lowerBound]))
                + Text(verbatim: String(text[match])).bold().foregroundColor(LanReadColors.accent)
                + Text(verbatim: String(text[match.upperBound...]))
        } else {
            Text(verbatim: text)
        }
    }
}

struct ReadingPassageRow: View {
    let passage: ReadingPassage
    let term: String

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(verbatim: passage.bookTitle).lineLimit(1)
                if let chapter = passage.chapter, !chapter.isEmpty {
                    Text(verbatim: "· " + chapter).lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption2.bold())
            }
            .font(.caption)
            .foregroundStyle(LanReadColors.secondary)
            if !passage.quote.isEmpty {
                PassageExcerpt(text: ReadingPassage.excerpt(passage.quote, around: term), term: term)
                    .font(.system(.body, design: .serif))
                    .lineSpacing(3)
                    .lineLimit(3)
            }
            if let note = passage.note, !note.isEmpty {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Image(systemName: "note.text").font(.caption)
                    PassageExcerpt(text: ReadingPassage.excerpt(note, around: term), term: term)
                        .lineLimit(3)
                }
                .font(.subheadline)
                .foregroundStyle(LanReadColors.success)
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .privacySensitive()
    }
}

/// The preview never starts a reading session. Only the explicit reading action
/// opens a reader, so checking another book cannot move either saved position.
struct ReadingPassageView: View {
    let passage: ReadingPassage
    var term = ""
    var allowsReading = true

    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var surroundingText: (before: String, after: String)?
    @State private var readerTarget: ReaderLaunchTarget?
    @State private var showingGuide = false

    private var guideChapter: Int? {
        if case .guide(let index) = passage.id.source { return index }
        return nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(verbatim: passage.bookTitle)
                    .font(.system(.title2, design: .serif, weight: .semibold))
                if let chapter = passage.chapter, !chapter.isEmpty {
                    PassageExcerpt(text: chapter, term: term)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(LanReadColors.secondary)
                }
                if let date = passage.date {
                    Text(date, style: .date).font(.caption).foregroundStyle(LanReadColors.secondary)
                }
                if let before = surroundingText?.before, !before.isEmpty {
                    Text(verbatim: before).foregroundStyle(LanReadColors.secondary)
                }
                if !passage.quote.isEmpty {
                    PassageExcerpt(text: passage.quote, term: term)
                        .font(.system(.body, design: .serif))
                        .padding(.leading, 12)
                        .overlay(alignment: .leading) {
                            Capsule().fill(LanReadColors.accent).frame(width: 3)
                        }
                        .accessibilityIdentifier("passage.quote")
                }
                if let after = surroundingText?.after, !after.isEmpty {
                    Text(verbatim: after).foregroundStyle(LanReadColors.secondary)
                }
                if let note = passage.note, !note.isEmpty {
                    Divider()
                    Label("highlight.action.note", systemImage: "note.text")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(LanReadColors.success)
                    PassageExcerpt(text: note, term: term).accessibilityIdentifier("passage.note")
                }
            }
            .font(.system(.body, design: .serif))
            .lineSpacing(6)
            .textSelection(.enabled)
            .frame(maxWidth: 640, alignment: .leading)
            .padding(22)
            .frame(maxWidth: .infinity)
        }
        .privacySensitive()
        .lanReadPage()
        .navigationTitle(guideChapter != nil || passage.id.source == .overview
                         ? Text("passage.guides") : Text("passage.preview"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let highlight = passage.highlight(in: context) {
                ToolbarItem(placement: .primaryAction) { PassageShareButton(highlight: highlight) }
            }
            if allowsReading {
                ToolbarItem(placement: .cancellationAction) {
                    Button("common.close") { dismiss() }.accessibilityIdentifier("passage.close")
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if allowsReading, let book = passage.book(in: context) {
                readingAction(book)
                    .buttonStyle(.borderedProminent)
                    .tint(LanReadColors.accent)
                    .foregroundStyle(LanReadColors.paper)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background(LanReadColors.paper)
            }
        }
        .accessibilityHidden(readerTarget != nil || showingGuide)
        .fullScreenCover(item: $readerTarget) { target in
            NavigationStack {
                ReaderView(book: target.book, initialLocation: target.location)
            }
        }
        .fullScreenCover(isPresented: $showingGuide) {
            if let book = passage.book(in: context) {
                if let guideChapter {
                    SkimmingModeView(book: book, startingChapterIndex: guideChapter,
                                     onClose: { showingGuide = false })
                } else {
                    SummarySkimmingContainer(book: book) { showingGuide = false }
                }
            }
        }
        .task(id: passage.id) {
            guard passage.highlight(in: context)?.isMergedFromHighlights != true,
                  let index = passage.readingLocation(in: context)?.chapterIndex,
                  let book = passage.book(in: context) else { return }
            surroundingText = await Self.contextAround(passage.quote, chapterIndex: index, metadata: book.metadata)
        }
    }

    @ViewBuilder
    private func readingAction(_ book: Book) -> some View {
        switch passage.id.source {
        case .highlight, .annotation:
            if let location = passage.readingLocation(in: context) {
                Button("passage.read") { readerTarget = ReaderLaunchTarget(book: book, location: location) }
                    .accessibilityIdentifier("passage.read")
            }
        case .body(let order):
            Button("passage.read") {
                let location = BookmarkLocation(chapterIndex: order, pageIndex: 0, chapterTitle: passage.chapter,
                                                searchText: term)
                readerTarget = ReaderLaunchTarget(book: book, location: location)
            }
            .accessibilityIdentifier("passage.read")
        case .overview, .guide:
            Button("passage.open_guide") { showingGuide = true }
                .accessibilityIdentifier("passage.guide")
        }
    }

    nonisolated static func contextAround(
        _ quote: String, chapterIndex: Int, metadata: String?
    ) async -> (before: String, after: String)? {
        guard !quote.isEmpty, let chapters = try? SkimmingModeService.storedChapters(metadata),
              let chapter = chapters.first(where: { $0.order == chapterIndex }) else { return nil }
        let text = chapter.content
        guard let match = text.range(of: quote), match == text.range(of: quote, options: .backwards) else { return nil }
        // Older EPUB metadata can repeat the XHTML <title> and the heading.
        var preceding = text[..<match.lowerBound]
        let heading = chapter.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !heading.isEmpty {
            for _ in 0..<2 where preceding.hasPrefix(heading) {
                let rest = preceding.dropFirst(heading.count)
                guard rest.isEmpty || rest.first?.isWhitespace == true else { break }
                preceding = rest.drop(while: \.isWhitespace)
            }
        }
        let before = preceding.suffix(190)
        let after = text[match.upperBound...].prefix(190)
        return ((before.startIndex == preceding.startIndex ? "" : "…") + before.trimmingCharacters(in: .whitespacesAndNewlines),
                after.trimmingCharacters(in: .whitespacesAndNewlines) + (after.endIndex == text.endIndex ? "" : "…"))
    }
}

struct PassageShareButton: View {
    let highlight: Highlight
    @State private var preview: Preview?
    @State private var rendering = false
    @State private var failed = false

    private struct Preview: Identifiable {
        let id = UUID()
        let image: UIImage
        let payload: HighlightShareCardPayload
    }

    var body: some View {
        Button {
            let payload = HighlightShareCardPayload.make(for: highlight, appSettings: .shared)
            rendering = true
            Task {
                defer { rendering = false }
                do {
                    let image = try await HighlightShareCardRenderer.renderImage(payload: payload, frameStyle: .none)
                    preview = Preview(image: image, payload: payload)
                } catch {
                    failed = true
                }
            }
        } label: {
            if rendering {
                ProgressView()
            } else {
                Image(systemName: "square.and.arrow.up").frame(width: 44, height: 44)
            }
        }
        .disabled(rendering)
        .accessibilityLabel(Text("highlight.list.share_note"))
        .accessibilityIdentifier("passage.share")
        .sheet(item: $preview) { preview in
            HighlightSharePreviewSheet(initialImage: preview.image, cardPayload: preview.payload)
        }
        .alert("highlight.share.generate_failed.title", isPresented: $failed) {
            Button("common.close", role: .cancel) {}
        } message: {
            Text("highlight.share.generate_failed.message")
        }
    }
}

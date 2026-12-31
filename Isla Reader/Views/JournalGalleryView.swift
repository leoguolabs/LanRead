import SwiftUI

struct JournalGalleryView: View {
    let query: String
    let savedOnly: Bool

    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage(AppSettings.journalGallerySavedKey) private var savedData = Data()
    @State private var topic = JournalGallery.Topic.all
    @State private var selected: JournalGallery.Artwork?

    private var savedIDs: Set<Int> {
        (try? JSONDecoder().decode(Set<Int>.self, from: savedData)) ?? []
    }

    var body: some View {
        if let gallery = JournalGallery.bundled {
            let saved = savedIDs
            let terms = query.split(whereSeparator: \.isWhitespace)
            let works = gallery.works.filter { work in
                (!savedOnly || saved.contains(work.id)) && work.matches(terms, topic: topic)
            }
            VStack(alignment: .leading, spacing: 16) {
                JournalTopicBar(options: JournalGallery.Topic.allCases, selection: $topic,
                                title: { $0.title }, identifier: { "journal.gallery.topic." + $0.rawValue })
                if works.isEmpty {
                    emptyState(noSaves: savedOnly && !gallery.works.contains { saved.contains($0.id) })
                } else {
                    ArtworkGrid(minimumWidth: minimumWidth) {
                        ForEach(works) { work in
                            card(work)
                        }
                    }
                }
            }
            .onChange(of: savedOnly) { if $0 { topic = .all } }
            .fullScreenCover(item: $selected) { work in
                ArtworkViewer(gallery: gallery, work: work, isSaved: bookmark(for: work))
            }
        } else {
            Text("journal.gallery.unavailable")
                .foregroundStyle(LanReadColors.secondary)
                .frame(maxWidth: .infinity).padding(.vertical, 32)
        }
    }

    private var minimumWidth: CGFloat {
        if typeSize.isAccessibilitySize { return 320 }
        return typeSize >= .xxLarge ? 190 : 132
    }

    private func bookmark(for work: JournalGallery.Artwork) -> Binding<Bool> {
        Binding(get: { savedIDs.contains(work.id) }, set: { flag in
            var ids = savedIDs
            if flag {
                ids.insert(work.id)
            } else {
                ids.remove(work.id)
            }
            if let data = try? JSONEncoder().encode(ids) { savedData = data }
        })
    }

    private func card(_ work: JournalGallery.Artwork) -> some View {
        ZStack(alignment: .topTrailing) {
            Button { selected = work } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Image(work.asset)
                        .resizable().scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .accessibilityHidden(true)
                    Text(verbatim: work.displayTitle)
                        .font(.system(.headline, design: .serif, weight: .semibold))
                        .foregroundStyle(LanReadColors.ink)
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 3)
                        .padding(.top, 4)
                    Text(verbatim: work.byline)
                        .font(.caption).foregroundStyle(LanReadColors.secondary)
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .multilineTextAlignment(.leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("journal.gallery.open.\(work.id)")
            ArtworkBookmark(title: work.displayTitle, isSaved: bookmark(for: work))
                .accessibilityIdentifier("journal.gallery.save.\(work.id)")
        }
    }

    private func emptyState(noSaves: Bool) -> some View {
        VStack(spacing: 10) {
            Image(systemName: noSaves ? "bookmark" : "magnifyingglass")
                .font(.title).accessibilityHidden(true)
            Text(noSaves ? "journal.gallery.no_saves" : "journal.gallery.no_results")
                .multilineTextAlignment(.center)
            if !noSaves && topic != .all {
                Button("journal.gallery.clear_topic") { topic = .all }
                    .frame(minHeight: 44)
            }
        }
        .foregroundStyle(LanReadColors.secondary)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }
}

/// The next card goes below the shortest column. Measuring the whole card
/// preserves the artwork's proportions and accounts for Dynamic Type.
private struct ArtworkGrid: Layout {
    let minimumWidth: CGFloat
    private let gap: CGFloat = 14
    private let rowSpacing: CGFloat = 22

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? minimumWidth
        return arrange(width: width.isFinite ? width : 1040, origin: nil, subviews: subviews)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        _ = arrange(width: bounds.width, origin: bounds.origin, subviews: subviews)
    }

    private func arrange(width: CGFloat, origin: CGPoint?, subviews: Subviews) -> CGSize {
        let columns = max(1, min(5, Int((width + gap) / (minimumWidth + gap))))
        let itemWidth = (width - CGFloat(columns - 1) * gap) / CGFloat(columns)
        let proposal = ProposedViewSize(width: itemWidth, height: nil)
        var heights = Array(repeating: CGFloat.zero, count: columns)
        for view in subviews {
            let column = heights.indices.min { heights[$0] < heights[$1] } ?? 0
            if let origin {
                let x = origin.x + CGFloat(column) * (itemWidth + gap)
                let y = origin.y + heights[column]
                view.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: proposal)
            }
            heights[column] += view.sizeThatFits(proposal).height + rowSpacing
        }
        return CGSize(width: width, height: max(0, (heights.max() ?? 0) - rowSpacing))
    }
}

struct ArtworkBookmark: View {
    let title: String
    @Binding var isSaved: Bool

    var body: some View {
        Button { isSaved.toggle() } label: {
            Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(.black.opacity(0.62), in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(isSaved ? "journal.gallery.remove" : "journal.gallery.save"))
        .accessibilityValue(Text(verbatim: title))
        .accessibilityAddTraits(isSaved ? .isSelected : [])
    }
}

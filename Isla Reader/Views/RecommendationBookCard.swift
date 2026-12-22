import SwiftUI
import UIKit

extension VerticalAlignment {
    private enum BookCoverBottom: AlignmentID {
        static func defaultValue(in dimensions: ViewDimensions) -> CGFloat { dimensions[.bottom] }
    }
    static let bookCoverBottom = VerticalAlignment(BookCoverBottom.self)
}

struct RecommendationBookCover: View {
    let book: RecommendedBook
    let title: String

    @State private var artwork: UIImage?

    @ViewBuilder private var jacket: some View {
        if let artwork {
            Image(uiImage: artwork).resizable().scaledToFit()
        } else {
            BookTypeCover(id: book.id, title: title, author: book.authors.first)
        }
    }

    var body: some View {
        let edge = RoundedRectangle(cornerRadius: 3, style: .continuous)
        jacket
            .task(id: RecommendationAPI.live.coverURLs(for: book)) {
                artwork = nil
                let data = await RecommendationAPI.live.coverData(for: book)
                if !Task.isCancelled { artwork = data.flatMap { UIImage(data: $0) } }
            }
            .clipShape(edge)
            .overlay { edge.strokeBorder(LanReadColors.ink.opacity(0.12), lineWidth: 0.7) }
            .shadow(color: .black.opacity(0.17), radius: 3, x: 0, y: 2)
            .accessibilityHidden(true)
    }
}

struct BookTypeCover: View {
    let id: String
    let title: String
    let author: String?

    var body: some View {
        let cloths = [Color(red: 0.16, green: 0.24, blue: 0.34),
                      Color(red: 0.45, green: 0.28, blue: 0.22),
                      Color(red: 0.20, green: 0.32, blue: 0.32),
                      Color(red: 0.43, green: 0.30, blue: 0.15),
                      Color(red: 0.31, green: 0.25, blue: 0.35)]
        let tone = id.utf8.reduce(0) { ($0 * 31 + Int($1)) % cloths.count }
        let foil = Color(red: 0.97, green: 0.90, blue: 0.75)
        return cloths[tone]
            .aspectRatio(2.0 / 3.0, contentMode: .fit)
            .overlay {
                GeometryReader { geometry in
                    let width = geometry.size.width
                    ZStack(alignment: .leading) {
                        LinearGradient(stops: [
                            .init(color: .black.opacity(0.27), location: 0),
                            .init(color: .clear, location: 0.04),
                            .init(color: .white.opacity(0.13), location: 0.055),
                            .init(color: .clear, location: 0.075)
                        ], startPoint: .leading, endPoint: .trailing)
                        Rectangle().strokeBorder(foil.opacity(0.45), lineWidth: max(0.5, width / 170))
                            .padding(width * 0.08)
                        VStack(alignment: .leading, spacing: width * 0.06) {
                            Rectangle().fill(foil).frame(width: width * 0.15, height: max(1, width * 0.012))
                            Text(verbatim: title)
                                .font(.system(size: width * 0.146, weight: .semibold, design: .serif))
                                .minimumScaleFactor(0.58).lineLimit(6)
                            Spacer(minLength: 0)
                            if let author {
                                Text(verbatim: author)
                                    .font(.system(size: width * 0.077, weight: .medium, design: .serif))
                                    .minimumScaleFactor(0.66).lineLimit(2)
                            }
                        }
                        .foregroundStyle(foil)
                        .padding(.horizontal, width * 0.15)
                        .padding(.vertical, width * 0.20)
                    }
                }
            }
    }
}

struct RecommendationBookCard: View {
    enum Style { case shelf, list, featured }

    let book: RecommendedBook
    let title: String
    let style: Style
    let periodLabel: String?
    let hasGuide: Bool
    let opening: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    private var authors: String { book.authors.joined(separator: " · ") }

    static func counts(for book: RecommendedBook) -> String {
        String.localizedStringWithFormat(NSLocalizedString("recommendations.counts", comment: ""),
                                         book.recommendations, book.readers)
    }

    var body: some View {
        Group {
            switch style {
            case .shelf: shelf
            case .list: list
            case .featured: featured
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: [title, authors, periodLabel ?? Self.counts(for: book),
            hasGuide ? NSLocalizedString("recommendations.has_guide", comment: "") : ""]
            .filter { !$0.isEmpty }.joined(separator: ", ")))
    }

    private var cover: some View {
        RecommendationBookCover(book: book, title: title)
            .overlay {
                if opening {
                    ProgressView().tint(.white).padding(9)
                        .background(.black.opacity(0.72), in: Circle())
                }
            }
    }

    private var shelf: some View {
        VStack(alignment: .leading, spacing: 0) {
            cover.frame(maxWidth: .infinity, alignment: .leading)
                .alignmentGuide(.bookCoverBottom) { $0[.bottom] }
            Text(verbatim: title)
                .font(.system(.headline, design: .serif, weight: .semibold))
                .foregroundStyle(LanReadColors.ink)
                .lineLimit(typeSize.isAccessibilitySize ? nil : 3)
                .padding(.top, 10)
            if !authors.isEmpty {
                Text(verbatim: authors)
                    .font(.subheadline).foregroundStyle(LanReadColors.secondary)
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 2).padding(.top, 3)
            }
            HStack(spacing: 12) {
                if let periodLabel {
                    Text(verbatim: periodLabel)
                } else {
                    Label { Text(book.recommendations, format: .number) } icon: { Image(systemName: "hand.thumbsup") }
                    Label { Text(book.readers, format: .number) } icon: { Image(systemName: "text.bubble") }
                }
                if hasGuide { Image(systemName: "book.fill").foregroundStyle(LanReadColors.accent) }
            }
            .font(.caption).monospacedDigit().foregroundStyle(LanReadColors.secondary)
            .padding(.top, 6)
        }
    }

    private var list: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Text(verbatim: title)
                    .font(.system(.title3, design: .serif, weight: .semibold))
                    .foregroundStyle(LanReadColors.ink)
                if !authors.isEmpty {
                    Text(verbatim: authors).font(.subheadline).foregroundStyle(LanReadColors.secondary)
                }
                Text(verbatim: periodLabel ?? Self.counts(for: book)).font(.footnote).foregroundStyle(LanReadColors.secondary)
                if hasGuide { guideLabel }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            cover.frame(width: 76, height: 102, alignment: .trailing)
        }
        .padding(.vertical, 11)
        .overlay(alignment: .bottom) { Rectangle().fill(LanReadColors.rule).frame(height: 0.7) }
    }

    private var guideLabel: some View {
        Label("recommendations.has_guide", systemImage: "book")
            .font(.caption.weight(.semibold)).foregroundStyle(LanReadColors.accent)
    }

    private var featured: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                guideLabel
                Text(verbatim: title)
                    .font(.system(.headline, design: .serif, weight: .semibold))
                    .foregroundStyle(LanReadColors.ink)
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                if let author = book.authors.first {
                    Text(verbatim: author).font(.caption).foregroundStyle(LanReadColors.secondary).lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            cover.frame(width: 55, height: 78, alignment: .trailing)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(LanReadColors.surface, in: RoundedRectangle(cornerRadius: 9))
        .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(LanReadColors.rule, lineWidth: 0.7) }
    }
}

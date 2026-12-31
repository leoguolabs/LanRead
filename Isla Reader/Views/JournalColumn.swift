import SwiftUI

struct JournalColumn: View {
    let source: JournalSource
    let followed: Bool
    let saved: Set<URL>
    let showAll: Bool
    let follow: () -> Void
    let bookmark: (JournalArticle) -> Void

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
            layout {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: "\(source.topic.title)  ·  \(source.kind.title)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(LanReadColors.accent)
                    Text(verbatim: source.author)
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: follow) {
                    Label(followed ? "journal.following" : "journal.follow",
                          systemImage: followed ? "checkmark" : "plus")
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .foregroundStyle(followed ? LanReadColors.success : LanReadColors.accent)
                        .background(followed ? LanReadColors.success.opacity(0.1) : LanReadColors.selection,
                                    in: Capsule())
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(followed ? Text("journal.unfollow") : Text("journal.follow"))
                .accessibilityValue(Text(verbatim: source.author))
                .accessibilityIdentifier("journal.follow." + source.id)
            }

            ForEach(source.articles.prefix(expanded || showAll ? source.articles.count : 1)) { article in
                articleRow(article)
                if let evidence = article.popularURL {
                    Link(destination: evidence) {
                        Label("journal.popular.source", systemImage: "chart.bar")
                            .font(.footnote.weight(.medium))
                    }
                }
                Divider()
            }

            Button { expanded.toggle() } label: {
                HStack(spacing: 6) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: source.name)
                            .multilineTextAlignment(.leading)
                            .font(.subheadline.weight(.medium))
                        if let audience {
                            Text(verbatim: audience)
                                .foregroundStyle(LanReadColors.secondary)
                                .font(.caption)
                        }
                    }
                    Spacer(minLength: 0)
                    if source.articles.count > 1 && !showAll && !expanded {
                        Text(verbatim: "+\(source.articles.count - 1)")
                            .font(.footnote.monospacedDigit().weight(.medium))
                    }
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.footnote.weight(.semibold))
                }
                .frame(minHeight: 44).contentShape(Rectangle())
            }
            .accessibilityHint(Text("journal.details"))
            .accessibilityIdentifier("journal.details." + source.id)
            if let survey = source.survey {
                Link(destination: survey.url) {
                    Label(String(format: LocalizationHelper.localizedString("journal.survey"),
                                 String(survey.year), String(survey.percentAtLeastEightOutOfTen)),
                          systemImage: "chart.bar")
                        .font(.footnote)
                        .multilineTextAlignment(.leading)
                }
            }
            if expanded { credits }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .lanReadControlSurface()
    }

    private func articleRow(_ article: JournalArticle) -> some View {
        let isSaved = saved.contains(article.id)
        return HStack(alignment: .top, spacing: 4) {
            Link(destination: article.url) {
                VStack(alignment: .leading, spacing: 7) {
                    Text(verbatim: article.title)
                        .multilineTextAlignment(.leading)
                        .font(.system(.title3, design: .serif, weight: .semibold))
                        .lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                        .foregroundStyle(LanReadColors.ink)
                    HStack(spacing: 6) {
                        if let date = article.publishedOn {
                            Text(verbatim: date)
                        }
                        Label("journal.original", systemImage: "arrow.up.right")
                    }
                    .font(.caption).foregroundStyle(LanReadColors.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .multilineTextAlignment(.leading)
            .accessibilityIdentifier("journal.article." + source.id)
            Button { bookmark(article) } label: {
                Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                    .font(.body)
                    .foregroundStyle(isSaved ? LanReadColors.accent : LanReadColors.secondary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isSaved ? Text("journal.unsave") : Text("journal.save"))
            .accessibilityValue(Text(verbatim: article.title))
            .accessibilityIdentifier("journal.save." + source.id)
        }
    }

    private var audience: String? {
        guard let size = source.subscribers ?? source.readers else { return nil }
        let value = size.formatted(.number.notation(.compactName).precision(.significantDigits(1...3)).locale(locale))
        let key = source.subscribers == nil ? "journal.readers" : "journal.subscribers"
        return String(format: LocalizationHelper.localizedString(key), value)
    }

    private var credits: some View {
        VStack(alignment: .leading, spacing: 8) {
            Link(destination: source.url) {
                Label(source.url.host ?? source.name, systemImage: "safari")
            }
            if let percent = source.approval, let count = source.ratingCount {
                Text(String(format: LocalizationHelper.localizedString("journal.approval"),
                            percent.formatted(.number.locale(locale)), count.formatted(.number.locale(locale))))
            }
            Link(destination: source.evidenceURL) {
                Label(String(format: LocalizationHelper.localizedString("journal.evidence"), source.verifiedOn),
                      systemImage: "checkmark.seal")
            }
            if let license = source.licenseURL {
                Link(destination: license) { Label("journal.license", systemImage: "link") }
            }
        }
        .font(.footnote)
    }
}

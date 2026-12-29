import Charts
import SwiftUI

struct RecommendationDetailView: View {
    let item: RecommendedBook
    let language: AppLanguage
    let period: RecommendationPeriod?
    let periodPosts: [BooklistPost]
    let openingOverview: Bool?
    let openGuide: (_ book: RecommendedBook, _ language: String, _ overview: Bool) -> Void
    let showBook: (RecommendedBook) -> Void
    let showMap: (RecommendedBook) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @ObservedObject private var discussions = DiscussionPreferences.shared
    @State private var details: RecommendationBookDetails?
    @State private var failed = false
    @State private var attempt = 0
    @State private var guideLanguage: String?
    @State private var expandedSynopsis = false

    private var book: RecommendedBook { details?.book ?? item }
    private var versions: [String: String] { book.guides }
    private var copy: BooklistCopy { BooklistCopy(language: language) }
    private var title: String { book.displayTitle(in: language) }
    private var bibliography: BooklistBibliography? { details?.context?.bibliography }
    private var shareURL: URL? {
        guard !book.isGuideHidden else { return nil }
        var parts = URLComponents(url: SecureServerConfig.discoverySiteURL, resolvingAgainstBaseURL: false)
        parts?.queryItems = [URLQueryItem(name: "book", value: book.id),
                             URLQueryItem(name: "ui", value: language.resolved().rawValue)]
        if let period { parts?.queryItems?.append(URLQueryItem(name: "view", value: period.rawValue)) }
        return parts?.url
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                identity
                if !book.isGuideHidden && (book.hasGuideMetadata || details != nil) { guide }
                statistics
                if let synopsis = bibliography?.synopsis(in: language), !synopsis.isEmpty {
                    introduction(synopsis)
                }
                publication
                if let years = details?.context?.years, !years.isEmpty { history(years) }
                if details != nil {
                    discussion
                    relatedBooks
                } else if failed {
                    Button("recommendations.offline") { attempt += 1 }
                } else {
                    ProgressView().frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
            .frame(maxWidth: 790, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .lanReadPage()
        .navigationTitle(copy["details"])
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showMap(book) } label: {
                    Label(copy["view.map"], systemImage: "sparkles")
                }
                .accessibilityIdentifier("recommendations.detail.map")
            }
            if let shareURL {
                ToolbarItem(placement: .navigationBarTrailing) {
                    ShareLink(item: shareURL, subject: Text(verbatim: title))
                        .labelStyle(.iconOnly)
                }
            } else if book.isGuideHidden {
                ToolbarItem(placement: .navigationBarTrailing) {
                    ShareLink(item: ([title] + book.authors).joined(separator: " · "))
                        .labelStyle(.iconOnly)
                }
            }
        }
        .task(id: attempt) {
            failed = false
            do {
                let value = try await RecommendationAPI.live.details(for: item.id)
                if !Task.isCancelled { details = value }
            } catch {
                if !Task.isCancelled { failed = true }
            }
        }
    }

    private var identity: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 18))
        return layout {
            RecommendationBookCover(book: book, title: title)
                .frame(maxWidth: 108, maxHeight: 164, alignment: .leading)
            VStack(alignment: .leading, spacing: 7) {
                Text(verbatim: title)
                    .font(.system(.title, design: .serif, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("recommendations.detail.title")
                if title != book.title {
                    Text(verbatim: book.title).font(.subheadline).foregroundStyle(LanReadColors.secondary)
                }
                if let period, let count = item.periodCount {
                    Text(verbatim: period.countLabel(count, copy: copy))
                        .font(.subheadline.weight(.semibold)).foregroundStyle(LanReadColors.accent)
                        .accessibilityIdentifier("recommendations.detail.period")
                }
                let subtitle = book.displaySubtitle(in: language) ?? bibliography?.subtitle
                if let subtitle, !subtitle.isEmpty {
                    Text(verbatim: subtitle).font(.subheadline.italic()).foregroundStyle(LanReadColors.secondary)
                }
                if !book.authors.isEmpty {
                    Text(verbatim: book.authors.joined(separator: " · ")).font(.subheadline.weight(.medium))
                }
                if let artwork = book.coverArtwork, artwork.page.scheme == "https" {
                    Link(destination: artwork.page) { Text(verbatim: artwork.credit).font(.caption) }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, 14).padding(.bottom, 20)
    }

    @ViewBuilder private var guide: some View {
        if let selection = GuideSelection.resolve(versions, preferred: guideLanguage ?? language.resolved().rawValue) {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .center) {
                    Text(verbatim: copy["guidesHeading"]).font(.headline).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                    if versions.count > 1 {
                        Menu {
                            Picker(copy["guideLanguage"], selection: Binding(get: { selection.language },
                                set: { guideLanguage = $0 })) {
                                ForEach(versions.keys.sorted(), id: \.self) { code in
                                    Text(verbatim: languageName(code)).tag(code)
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text(verbatim: languageName(selection.language))
                                Image(systemName: "chevron.down").font(.caption2)
                            }
                            .font(.caption.weight(.semibold)).frame(minHeight: 44)
                        }
                        .accessibilityLabel(Text(verbatim: copy["guideLanguage"]))
                        .accessibilityValue(Text(verbatim: languageName(selection.language)))
                        .accessibilityIdentifier("recommendations.detail.language")
                    } else {
                        Text(verbatim: languageName(selection.language)).font(.caption)
                    }
                }
                let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
                layout {
                    guideButton("readQuickGuide", systemImage: "text.alignleft", selection: selection, overview: true)
                    guideButton("chapterOverview", systemImage: "book", selection: selection, overview: false)
                }
                GuideRightsNotice(rights: GuideRights(
                    copy: copy, title: title, author: book.authors.joined(separator: ", "),
                    workID: book.id, language: selection.language
                ))
            }
            .padding(.horizontal, 14).padding(.vertical, 9)
            .lanReadControlSurface()
            .padding(.bottom, 18)
        } else {
            Label("recommendations.pending_detail", systemImage: "book.closed")
                .font(.footnote).foregroundStyle(LanReadColors.secondary)
                .accessibilityIdentifier("recommendations.detail.pending")
                .padding(.bottom, 17)
        }
    }

    private func languageName(_ code: String) -> String {
        AppLanguage(rawValue: code)?.displayName ?? language.locale.localizedString(forIdentifier: code) ?? code
    }

    private func guideButton(_ key: String, systemImage: String, selection: GuideSelection, overview: Bool) -> some View {
        Button { openGuide(book, selection.language, overview) } label: {
            Group {
                if openingOverview == overview { ProgressView() }
                else { Label(copy[key], systemImage: systemImage) }
            }
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(overview ? LanReadColors.paper : LanReadColors.accent)
                .background(overview ? LanReadColors.accent : LanReadColors.selection,
                            in: RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain).disabled(openingOverview != nil)
        .accessibilityLabel(Text(verbatim: copy[key]))
        .accessibilityIdentifier(overview ? "recommendations.detail.overview" : "recommendations.detail.chapters")
    }

    private func section<Content: View>(_ key: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Rectangle().fill(LanReadColors.rule).frame(height: 1)
            Text(verbatim: copy[key])
                .font(.system(.title3, design: .serif, weight: .semibold)).accessibilityAddTraits(.isHeader)
            content()
        }
        .padding(.bottom, 20)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var statistics: some View {
        section("hnShelf") {
            let columns = Array(repeating: GridItem(.flexible(), alignment: .topLeading),
                                count: typeSize.isAccessibilitySize ? 2 : 4)
            LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
                statistic(book.recommendations, "explicitlyRecommended")
                statistic(book.readers, "readers")
                statistic(book.mentions, "mentions")
                statistic(book.score, "score")
            }
        }
    }

    private func statistic(_ value: Int?, _ key: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: value.map { $0.formatted(.number.locale(language.locale)) } ?? "—")
                .font(.system(.title2, design: .serif, weight: .medium)).monospacedDigit()
            Text(verbatim: copy[key]).font(.caption).foregroundStyle(LanReadColors.secondary)
        }
        .accessibilityElement(children: .combine).accessibilityIdentifier("recommendations.detail." + key)
    }

    private func introduction(_ synopsis: String) -> some View {
        let chinese = language.isChinese || bibliography?.summary == nil
        let limit = chinese ? 145 : 330
        let shortened = synopsis.count > limit + 55
        let prefix = synopsis.prefix(limit)
        let wordBreak = chinese ? nil : prefix.lastIndex(where: \.isWhitespace)
        let excerpt = String(prefix[..<(wordBreak ?? prefix.endIndex)])
        return section("bookIntro") {
            Text(verbatim: shortened && !expandedSynopsis ? excerpt.trimmingCharacters(in: .whitespacesAndNewlines) + "…" : synopsis)
                .font(.body).lineSpacing(3)
                .accessibilityIdentifier("recommendations.detail.synopsis")
            HStack {
                if shortened {
                    Button(copy[expandedSynopsis ? "showLess" : "showMore"]) { expandedSynopsis.toggle() }
                }
                Spacer()
                if let url = URL(string: "https://hackerbooks.qiaomu.ai/book/" + book.id) {
                    Link(destination: url) { Label("Hacker Books", systemImage: "arrow.up.right") }
                }
            }
            .font(.footnote.weight(.medium))
        }
    }

    private var publication: some View {
        section("bookRecord") {
            if let year = book.year { fact("firstEdition", String(year)) }
            if !book.topics.isEmpty {
                fact("topic", book.topics.map { topic in
                    let key = "topic." + topic
                    return copy[key] == key ? topic : copy[key]
                }.joined(separator: " · "))
            }
            if let bibliography {
                let pageCount = bibliography.pages.map {
                    copy["pageCount"].replacingOccurrences(of: "{count}", with: $0.formatted(.number.locale(language.locale)))
                }
                let edition = [bibliography.publisher, bibliography.editionYear.map(String.init), pageCount]
                    .compactMap { $0 }.joined(separator: " · ")
                if !edition.isEmpty { fact("catalogEdition", edition) }
                if let isbn = bibliography.isbn {
                    let url = bibliography.source ?? URL(string: "https://openlibrary.org/isbn/" + isbn)
                    if let url { Link(destination: url) { fact("editionISBN", isbn + " ↗") } }
                }
            }
            if let url = URL(string: "https://openlibrary.org/works/" + book.id) {
                Link(destination: url) { Label("Open Library", systemImage: "arrow.up.right") }.font(.footnote.weight(.medium))
            }
        }
    }

    private func fact(_ key: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: copy[key]).font(.caption).foregroundStyle(LanReadColors.secondary)
            Text(verbatim: value).font(.subheadline)
        }
        .accessibilityElement(children: .combine)
    }

    private func history(_ years: [BooklistYear]) -> some View {
        let firstYear = years.first?.year ?? 0
        let lastYear = years.last?.year ?? firstYear
        return section("bookHistory") {
            if let peak = years.max(by: { $0.mentions < $1.mentions }) {
                Text(verbatim: copy["historyPeak"]
                    .replacingOccurrences(of: "{year}", with: String(peak.year))
                    .replacingOccurrences(of: "{count}", with: peak.mentions.formatted(.number.locale(language.locale))))
                    .font(.footnote).foregroundStyle(LanReadColors.secondary)
            }
            Chart(years) { row in
                BarMark(x: .value(copy["year"], Double(row.year)), y: .value(copy["mentions"], row.mentions))
                    .foregroundStyle(LanReadColors.accent)
                    .accessibilityLabel(String(row.year)).accessibilityValue(String(row.mentions))
            }
            .chartXScale(domain: (Double(firstYear) - 0.5)...(Double(lastYear) + 0.5))
            .chartXAxis(.hidden).chartYAxis(.hidden).frame(height: 62)
            HStack {
                Text(verbatim: String(firstYear))
                Spacer()
                if firstYear != lastYear { Text(verbatim: String(lastYear)) }
            }
            .font(.caption).foregroundStyle(LanReadColors.secondary)
            DisclosureGroup(copy["showYearlyReaders"]) {
                Grid(alignment: .leading, horizontalSpacing: 6, verticalSpacing: 7) {
                    GridRow {
                        ForEach(["year", "mentions", "recommended", "neutralReaders", "criticalReaders"], id: \.self) {
                            Text(verbatim: copy[$0]).font(.caption2)
                        }
                    }
                    ForEach(years) { row in
                        GridRow {
                            Text(verbatim: String(row.year))
                            Text(row.mentions, format: .number)
                            Text(row.recommended, format: .number)
                            Text(row.neutral, format: .number)
                            Text(row.critical, format: .number)
                        }
                    }
                }
                .font(.caption.monospacedDigit()).padding(.top, 8)
            }
            .font(.subheadline)
        }
    }

    private var discussion: some View {
        let periodPosts = discussions.visible(self.periodPosts)
        let periodIDs = Set(periodPosts.map(\.id))
        let excerpts = discussions.visible(details?.excerpts ?? []).filter { !periodIDs.contains($0.id) }
        let citations = discussions.visible(details?.context?.citations ?? []).filter { !periodIDs.contains($0.id) }
        return VStack(alignment: .leading, spacing: 0) {
            if let period, !periodPosts.isEmpty {
                section("view." + period.rawValue) { discussionRows(periodPosts) }
            }
            if periodPosts.isEmpty || !excerpts.isEmpty || !citations.isEmpty {
                section("discussion") {
                    if periodPosts.isEmpty && excerpts.isEmpty {
                        Text(verbatim: copy["noExcerpts"]).font(.footnote).foregroundStyle(LanReadColors.secondary)
                    }
                    discussionRows(excerpts)
                    ForEach(["r", "c", "n"], id: \.self) { stance in
                        let posts = citations.filter { $0.content == stance }
                        if !posts.isEmpty {
                            DisclosureGroup(copy[stance == "r" ? "recommendPosts" : (stance == "c" ? "criticPosts" : "neutralPosts")]) {
                                ForEach(posts) { post in
                                    HStack {
                                        Link(destination: post.url) {
                                            HStack {
                                                Text(verbatim: post.author)
                                                Spacer()
                                                Text(verbatim: post.date)
                                                Image(systemName: "arrow.up.right")
                                            }.padding(.vertical, 6)
                                        }
                                        discussionActions(post)
                                    }.font(.footnote)
                                }
                            }
                            .font(.subheadline)
                        }
                    }
                }
            }
        }
    }

    private func discussionRows(_ posts: [BooklistPost]) -> some View {
        ForEach(posts) { post in
            VStack(alignment: .leading, spacing: 7) {
                if !post.content.isEmpty { Text(verbatim: post.content).font(.callout) }
                HStack(spacing: 4) {
                    Link(destination: post.url) {
                        HStack(spacing: 6) {
                            Text(verbatim: post.author).fontWeight(.semibold)
                            Text(verbatim: post.date)
                            Spacer(minLength: 4)
                            Text(verbatim: copy["originalDiscussion"])
                            Image(systemName: "arrow.up.right").font(.caption2)
                        }
                        .frame(minHeight: 32)
                    }
                    .font(.footnote)
                    .accessibilityLabel(Text(verbatim: [copy["originalDiscussion"], post.author, post.date].joined(separator: ", ")))
                    .accessibilityIdentifier("recommendations.detail.post.\(post.id)")
                    discussionActions(post)
                }
            }
            .padding(.leading, 11)
            .overlay(alignment: .leading) { Rectangle().fill(LanReadColors.rule).frame(width: 2) }
        }
    }

    private func discussionActions(_ post: BooklistPost) -> some View {
        Menu {
            Button(role: .destructive) {
                discussions.hide(post.author)
            } label: {
                Label("discussion.hide_author", systemImage: "person.slash")
            }
            Link(destination: reportURL(for: post)) {
                Label("discussion.report", systemImage: "flag")
            }
            Text(GuideRights.email)
        } label: {
            Image(systemName: "ellipsis.circle")
                .font(.body)
                .frame(width: 44, height: 44)
        }
        .accessibilityLabel(Text("discussion.options"))
        .accessibilityIdentifier("discussion.options.\(post.id)")
    }

    private func reportURL(for post: BooklistPost) -> URL {
        var mail = URLComponents()
        mail.scheme = "mailto"
        mail.path = GuideRights.email
        mail.queryItems = [
            URLQueryItem(name: "subject", value: NSLocalizedString("discussion.report", comment: "")),
            URLQueryItem(name: "body", value: post.url.absoluteString + "\n\n")
        ]
        return mail.url ?? URL(string: "mailto:\(GuideRights.email)")!
    }

    @ViewBuilder private var relatedBooks: some View {
        if let details {
            relatedSection(details.suggestions, key: details.sameDiscussion ? "sameDiscussion" : "sameTopic")
            relatedSection(details.related, key: "relatedBooks")
        }
    }

    @ViewBuilder private func relatedSection(_ books: [RecommendedBook], key: String) -> some View {
        if !books.isEmpty {
            section(key) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 16) {
                        ForEach(books) { item in
                            let name = item.displayTitle(in: language)
                            VStack(alignment: .leading, spacing: 2) {
                                Button { showBook(item) } label: {
                                    VStack(alignment: .leading, spacing: 8) {
                                        RecommendationBookCover(book: item, title: name)
                                            .frame(width: 96, height: 138, alignment: .bottomLeading)
                                        Text(verbatim: name).font(.subheadline.weight(.semibold)).lineLimit(3)
                                    }.frame(width: 108, alignment: .leading)
                                }
                                .buttonStyle(.plain).accessibilityLabel(Text(verbatim: name))
                                .accessibilityIdentifier("recommendations.detail.related." + item.id)
                                if let artwork = item.coverArtwork, artwork.credit == "Google Books", artwork.page.scheme == "https" {
                                    Link(destination: artwork.page) { Text(verbatim: artwork.credit).font(.caption2) }
                                }
                            }
                        }
                    }.padding(.vertical, 3)
                }
            }
        }
    }
}

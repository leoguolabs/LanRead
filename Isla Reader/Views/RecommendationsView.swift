import CoreData
import SwiftUI

struct RecommendationLink: Equatable {
    let workID: String
    let language: String?
    let chapterIndex: Int?
    let showOverview: Bool
    let requestID = UUID()
}

struct RecommendationReaderTarget: Identifiable {
    let id = UUID()
    let book: Book
    let chapterIndex: Int?
    let showOverview: Bool
}

struct RecommendationsView: View {
    @Binding var link: RecommendationLink?
    let openReader: (RecommendationReaderTarget) -> Void
    @ObservedObject private var settings = AppSettings.shared
    @Environment(\.managedObjectContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize
    @FocusState private var searchFocused: Bool
    @AppStorage(AppSettings.recommendationLayoutKey) private var layout: CatalogLayout = .shelf
    @State private var period: RecommendationPeriod? = .quarterly
    @State private var rankings: DiscoveryRankings?
    @State private var catalogBooks: [RecommendedBook] = []
    @State private var map: BookMap?
    @State private var featured: [RecommendedBook] = []
    @State private var total = 0
    @State private var nextOffset: Int?
    @State private var requestID: UUID?
    @State private var search = ""
    @State private var readyOnly = false
    @State private var offline = false
    @State private var openRequest: OpenRequest?
    @State private var guideTask: Task<Void, Never>?

    private enum Destination: Hashable {
        case detail(RecommendedBook, RecommendationPeriod?)
        case map(RecommendedBook?)
    }

    @State private var path: [Destination] = []
    @State private var errorMessage: String?

    private enum CatalogLayout: String { case shelf, list }

    private struct OpenRequest {
        let book: RecommendedBook
        let showOverview: Bool
        let token = UUID()
    }

    private var loading: Bool { requestID != nil }
    private var copy: BooklistCopy { BooklistCopy(language: settings.language) }
    private var activePeriod: RecommendationPeriod? { filtersForRequest.search.isEmpty ? period : nil }
    private var books: [RecommendedBook] {
        if let activePeriod { return rankings?[activePeriod].books ?? [] }
        return catalogBooks
    }

    private var preferredLanguage: String { settings.language.resolved().rawValue }

    private struct Filters: Equatable {
        let search: String
        let readyOnly: Bool
        let ranked: Bool

        var allowsPreview: Bool { !readyOnly && !search.isEmpty }
    }

    private var filtersForRequest: Filters {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return Filters(search: query, readyOnly: readyOnly, ranked: period != nil && query.isEmpty)
    }

    var body: some View {
        NavigationStack(path: $path) {
            GeometryReader { geometry in
                let margin: CGFloat = geometry.size.width < 600 ? 18 : 32
                let width = min(1040, max(0, geometry.size.width - margin * 2))
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        header(width: width)
                        if !readyOnly && period == nil && filtersForRequest.search.isEmpty {
                            featuredGuides(width: width)
                        }
                        catalog(width: width)
                    }
                    .frame(width: width)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12)
                    .padding(.bottom, 36)
                }
                .scrollDismissesKeyboard(.interactively)
                .refreshable {
                    // Let an accepted pull finish even if SwiftUI cancels the refresh-control task.
                    await Task { await refresh() }.value
                }
            }
            .lanReadPage()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(sizeClass == .compact ? .hidden : .automatic, for: .navigationBar)
            .navigationDestination(for: Destination.self) { destination in
                switch destination {
                case let .detail(item, source):
                    RecommendationDetailView(item: updatedBook(item), language: settings.language, period: source,
                        periodPosts: source.flatMap { rankings?[$0].commentsByBook[item.id] } ?? [],
                        openingOverview: openRequest?.book.id == item.id ? openRequest?.showOverview : nil,
                        openGuide: { book, language, overview in
                            readGuide(book, language: language, chapterIndex: overview ? nil : 0, showOverview: overview)
                        }, showBook: showDetails, showMap: { path.append(.map($0)) })
                        .onDisappear {
                            if openRequest?.book.id == item.id { cancelGuide() }
                        }
                case let .map(focus):
                    BookMapView(map: $map, initialFocus: focus, language: settings.language, showBook: showDetails)
                }
            }
        }
        .task(id: filtersForRequest) {
            RecommendationCatalog.discardLegacyBrowseCache()
            catalogBooks = []
            featured = []
            nextOffset = nil
            total = 0
            offline = false
            guard scenePhase != .background else { return }
            await refresh(debounce: !filtersForRequest.search.isEmpty)
        }
        .onChange(of: scenePhase) { phase in
            if phase == .background { search = "" }
            if phase == .active { Task { await refresh() } }
        }
        .task(id: link) { await consumeLink() }
        .onDisappear { cancelGuide() }
        .alert(Text("tab.recommendations"), isPresented: Binding(
            get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } }
        )) {
            Button("common.close") { errorMessage = nil }
        } message: { Text(errorMessage ?? "") }
    }

    private func header(width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if width >= 600 && !typeSize.isAccessibilitySize {
                HStack(spacing: 16) {
                    masthead
                    Spacer(minLength: 0)
                    searchField.frame(maxWidth: 300)
                    layoutSwitch
                }
            } else {
                masthead
                HStack(spacing: 12) {
                    searchField
                    layoutSwitch
                }
            }
            ViewThatFits(in: .horizontal) {
                filters.fixedSize(horizontal: true, vertical: false)
                ScrollView(.horizontal, showsIndicators: false) { filters }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .bottom) { Rectangle().fill(LanReadColors.rule).frame(height: 0.7) }
            networkStatus
        }
    }

    private var masthead: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text("recommendations.booklists")
                    .font(.system(.largeTitle, design: .serif, weight: .semibold))
                    .foregroundStyle(LanReadColors.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Button {
                    searchFocused = false
                    path.append(.map(nil))
                } label: {
                    Label(copy["view.map"], systemImage: "sparkles")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(LanReadColors.accent)
                        .frame(minHeight: 44)
                }
                .accessibilityIdentifier("recommendations.map")
            }
            Text(verbatim: copy["homeSource"])
                .font(.footnote).foregroundStyle(LanReadColors.secondary)
                .accessibilityIdentifier("recommendations.source")
        }
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").accessibilityHidden(true)
            TextField("recommendations.search", text: $search,
                      prompt: Text("recommendations.search").foregroundColor(LanReadColors.secondary))
                .foregroundStyle(LanReadColors.ink)
                .textInputAutocapitalization(.never).disableAutocorrection(true)
                .focused($searchFocused).submitLabel(.search)
                .privacySensitive()
                .onSubmit { searchFocused = false }
                .accessibilityAddTraits(.isSearchField)
                .accessibilityIdentifier("recommendations.search")
            if !search.isEmpty {
                Button { search = "" } label: {
                    Image(systemName: "xmark.circle.fill").frame(minWidth: 36, minHeight: 44)
                }
                .accessibilityLabel(Text("recommendations.clear_search"))
            }
        }
        .font(.subheadline)
        .foregroundStyle(LanReadColors.secondary)
        .padding(.horizontal, 12).frame(minHeight: 44)
        .lanReadControlSurface()
    }

    private var layoutSwitch: some View {
        HStack(spacing: 0) {
            layoutButton(.shelf, symbol: "square.grid.2x2", title: "recommendations.layout.shelf")
            layoutButton(.list, symbol: "list.bullet", title: "recommendations.layout.list")
        }
        .padding(.horizontal, 3)
        .lanReadControlSurface()
    }

    private func layoutButton(_ mode: CatalogLayout, symbol: String, title: LocalizedStringKey) -> some View {
        Button { layout = mode } label: {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(layout == mode ? LanReadColors.accent : LanReadColors.secondary)
                .frame(width: 42, height: 34)
                .background(layout == mode ? LanReadColors.selection : .clear, in: RoundedRectangle(cornerRadius: 7))
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
        .accessibilityAddTraits(layout == mode ? .isSelected : [])
        .accessibilityIdentifier("recommendations.layout." + mode.rawValue)
    }

    private var filters: some View {
        HStack(spacing: 16) {
            ForEach(RecommendationPeriod.allCases, id: \.self) { option in
                filterButton(Text(verbatim: copy["view." + option.rawValue]), period: option)
            }
            filterButton(Text("recommendations.all"))
            filterButton(Text("recommendations.ready"), ready: true)
        }
    }

    private func filterButton(_ title: Text, period option: RecommendationPeriod? = nil, ready: Bool = false) -> some View {
        let selected = activePeriod == option && readyOnly == ready
        return Button {
            if option != nil { search = "" }
            searchFocused = false
            period = option
            readyOnly = ready
        } label: {
            title
                .font(.subheadline.weight(selected ? .bold : .medium))
                .foregroundStyle(selected ? LanReadColors.ink : LanReadColors.secondary)
                .frame(minHeight: 44)
                .overlay(alignment: .bottom) {
                    if selected { Capsule().fill(LanReadColors.accent).frame(height: 2) }
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("recommendations.filter." + (option?.rawValue ?? (ready ? "ready" : "all")))
    }

    @ViewBuilder private var networkStatus: some View {
        if offline {
            Button { Task { await refresh() } } label: {
                Label("recommendations.offline", systemImage: "arrow.clockwise.icloud")
                    .font(.caption).foregroundStyle(LanReadColors.secondary).frame(minHeight: 44)
            }
        }
    }

    @ViewBuilder private func featuredGuides(width: CGFloat) -> some View {
        if !featured.isEmpty {
            let visibleSlots = min(2, featured.count)
            let cardWidth = width >= 570 ? (width - CGFloat(visibleSlots - 1) * 12) / CGFloat(visibleSlots)
                : (featured.count == 1 ? width : width * 0.86)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(featured) { item in
                        bookButton(item, style: .featured).frame(width: cardWidth)
                    }
                }
            }
            .padding(.top, 16)
        }
    }

    private func catalog(width: CGFloat) -> some View {
        let section: LocalizedStringKey = !filtersForRequest.search.isEmpty ? "recommendations.search_results"
            : (readyOnly ? "recommendations.ready" : "recommendations.ranking")
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if let activePeriod, let snapshot = rankings?[activePeriod] {
                    let date = Date(timeIntervalSince1970: snapshot.asOf)
                    let timestamp = date.formatted(.dateTime.year().month().day().hour().minute().locale(settings.language.locale))
                    Text(verbatim: copy["rankingUpdated"].replacingOccurrences(of: "{date}", with: timestamp))
                        .font(.footnote).foregroundStyle(LanReadColors.secondary)
                        .accessibilityIdentifier("recommendations.updated")
                } else if activePeriod == nil {
                    Text(section)
                        .font(.system(.title2, design: .serif, weight: .semibold))
                        .foregroundStyle(LanReadColors.ink).accessibilityAddTraits(.isHeader)
                }
                Spacer(minLength: 0)
                let count = (activePeriod == nil ? total : books.count).formatted(.number.locale(settings.language.locale))
                Text(verbatim: copy["bookCount"].replacingOccurrences(of: "{count}", with: count))
                    .font(.caption.monospacedDigit())
                    .accessibilityIdentifier("recommendations.total")
                    .foregroundStyle(LanReadColors.secondary)
            }
            .padding(.bottom, layout == .shelf ? 14 : 3)
            if layout == .shelf {
                shelf(books[...], width: width)
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(books) { bookButton($0, style: .list) }
                }
            }
            if let nextOffset, !loading || filtersForRequest.allowsPreview {
                Button("recommendations.more") { Task { await refresh(offset: nextOffset) } }
                    .frame(maxWidth: .infinity, minHeight: 48).padding(.top, 12)
            } else if loading {
                ProgressView().frame(maxWidth: .infinity).padding(.vertical, 22)
            } else if books.isEmpty && !offline {
                Text("recommendations.empty").foregroundStyle(LanReadColors.secondary)
                    .frame(maxWidth: .infinity).padding(.vertical, 30)
            }
        }
        .padding(.top, 20)
    }

    private func shelf(_ items: ArraySlice<RecommendedBook>, width: CGFloat) -> some View {
        let gap: CGFloat = width < 600 ? 16 : 22
        let minimum: CGFloat = typeSize.isAccessibilitySize ? 260 : (width < 600 ? 128 : 150)
        let columns = max(1, Int((width + gap) / (minimum + gap)))
        let bookWidth = max(0, width - gap * CGFloat(columns - 1)) / CGFloat(columns)
        let starts = stride(from: items.startIndex, to: items.endIndex, by: columns)
        return LazyVStack(alignment: .leading, spacing: 24) {
            ForEach(Array(starts), id: \.self) { start in
                let row = items[start..<min(start + columns, items.endIndex)]
                HStack(alignment: .bookCoverBottom, spacing: gap) {
                    ForEach(Array(row.enumerated()), id: \.element.id) { column, book in
                        bookButton(book, style: .shelf).frame(width: bookWidth)
                            .accessibilitySortPriority(Double(row.count - column))
                    }
                }
                .accessibilityElement(children: .contain)
            }
        }
    }

    private func bookButton(_ item: RecommendedBook, style: RecommendationBookCard.Style) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Button { showDetails(item, source: activePeriod) } label: {
                RecommendationBookCard(book: item, title: item.displayTitle(in: settings.language), style: style,
                                       periodLabel: activePeriod.flatMap { period in
                                           item.periodCount.map { period.countLabel($0, copy: copy) }
                                       }, hasGuide: !item.guides.isEmpty, opening: openRequest?.book.id == item.id)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier((style == .featured ? "featuredRecommendation." : "recommendation.") + item.id)
            if let artwork = item.coverArtwork, artwork.credit == "Google Books", artwork.page.scheme == "https" {
                Link(destination: artwork.page) { Text(verbatim: artwork.credit).font(.caption2) }
            }
        }
    }

    // A book may be opened from the bundled index while its guide list is still loading.
    private func updatedBook(_ item: RecommendedBook) -> RecommendedBook {
        guard !item.hasGuideMetadata else { return item }
        if let current = catalogBooks.first(where: { $0.id == item.id && $0.hasGuideMetadata }) {
            return current
        }
        if let map, let index = map.indices[item.id] { return map.books[index] }
        return item
    }

    private func showDetails(_ item: RecommendedBook) {
        showDetails(item, source: nil)
    }

    private func showDetails(_ item: RecommendedBook, source: RecommendationPeriod?) {
        searchFocused = false
        if case let .detail(current, _) = path.last, current.id == item.id { return }
        path.append(.detail(item, source))
    }

    @MainActor
    private func readGuide(_ item: RecommendedBook, language: String, chapterIndex: Int?, showOverview: Bool) {
        guard let selection = GuideSelection.resolve(item.guides, preferred: language) else {
            showDetails(item)
            return
        }
        cancelGuide()
        let request = OpenRequest(book: item, showOverview: showOverview)
        openRequest = request
        // A split-view column can unmount its root after a push. Start the requested
        // read here so opening a guide also works from the book detail on iPad.
        guideTask = Task { @MainActor in
            defer {
                if openRequest?.token == request.token {
                    openRequest = nil
                    guideTask = nil
                }
            }
            do {
                try Task.checkCancellation()
                let book = try await RecommendationCatalog.open(item, selection: selection, in: context)
                try Task.checkCancellation()
                openReader(RecommendationReaderTarget(book: book, chapterIndex: chapterIndex, showOverview: showOverview))
            } catch {
                if !Task.isCancelled { errorMessage = NSLocalizedString("recommendations.open_error", comment: "") }
            }
        }
    }

    private func cancelGuide() {
        guideTask?.cancel()
        guideTask = nil
        openRequest = nil
    }

    @MainActor private func consumeLink() async {
        guard let request = link else { return }
        do {
            let item: RecommendedBook
            if let listed = (books + featured).first(where: { $0.id == request.workID }) {
                item = listed
            } else {
                item = try await RecommendationAPI.live.details(for: request.workID).book
            }
            guard !Task.isCancelled, link == request else { return }
            link = nil
            if request.chapterIndex != nil || request.showOverview {
                readGuide(item, language: request.language ?? preferredLanguage,
                          chapterIndex: request.chapterIndex, showOverview: request.showOverview)
            } else {
                showDetails(item)
            }
        } catch {
            guard !Task.isCancelled, link == request else { return }
            link = nil
            let key = (error as? URLError)?.code == .resourceUnavailable
                ? "recommendations.not_found" : "recommendations.offline"
            errorMessage = NSLocalizedString(key, comment: "")
        }
    }

    @MainActor private func refresh(offset: Int = 0, debounce: Bool = false) async {
        let filter = filtersForRequest
        let token = UUID()
        requestID = token
        defer { if requestID == token { requestID = nil } }
        do {
            if debounce { try await Task.sleep(nanoseconds: 250_000_000) }
            if filter.ranked {
                let snapshots = try await RecommendationAPI.live.rankings()
                guard !Task.isCancelled, requestID == token, filtersForRequest == filter else { return }
                rankings = snapshots
                offline = false
                return
            }

            // Refresh every visible search result together so that paging during a
            // slow request never mixes bundled titles with a different live order.
            let api = RecommendationAPI.live
            let start = filter.allowsPreview ? 0 : offset
            let limit = filter.allowsPreview ? offset + RecommendationAPI.searchPageSize : RecommendationAPI.searchPageSize
            if filter.allowsPreview {
                nextOffset = nil
                if let preview = try await api.searchPreview(filter.search, limit: limit) {
                    guard !Task.isCancelled, requestID == token, filtersForRequest == filter else { return }
                    display(preview, offset: 0)
                }
            }
            let page = try await api.page(search: filter.search, readyOnly: filter.readyOnly, offset: start, searchLimit: limit)
            guard !Task.isCancelled, requestID == token, filtersForRequest == filter else { return }
            display(page, offset: start)
        } catch {
            guard !Task.isCancelled, requestID == token, filtersForRequest == filter else { return }
            offline = true
            DebugLogger.warning("Discover catalog unavailable, code \((error as NSError).code)")
        }
    }

    @MainActor private func display(_ page: RecommendationPage, offset: Int) {
        if offset == 0 {
            catalogBooks = page.books
            featured = page.featured
        } else {
            let existing = Set(catalogBooks.map(\.id))
            catalogBooks.append(contentsOf: page.books.filter { !existing.contains($0.id) })
        }
        total = page.total
        nextOffset = page.nextOffset
        offline = false
    }
}

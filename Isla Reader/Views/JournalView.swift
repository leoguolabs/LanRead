import SwiftUI

struct JournalView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(AppSettings.journalLibraryKey) private var libraryData = Data()
    @State private var catalog = JournalCatalog.local()
    @State private var filter = JournalCatalog.Filter()
    @State private var gallery = false
    @State private var showingSearch = false
    @FocusState private var searching: Bool
    @State private var showingAbout = false
    @State private var refreshFailed = false
    @State private var loading = false

    private var library: JournalLibrary {
        (try? JSONDecoder().decode(JournalLibrary.self, from: libraryData)) ?? JournalLibrary()
    }

    private func editLibrary(_ change: (inout JournalLibrary) -> Void) {
        var updated = library
        change(&updated)
        if let data = try? JSONEncoder().encode(updated) { libraryData = data }
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                let margin: CGFloat = geometry.size.width < 600 ? 18 : 32
                let width = min(1040, max(0, geometry.size.width - margin * 2))
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        header
                        if gallery {
                            JournalGalleryView(query: filter.query, savedOnly: filter.savedOnly)
                        } else {
                            columns(width: width)
                        }
                    }
                    .frame(width: width)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12)
                    .padding(.bottom, 36)
                }
                .scrollDismissesKeyboard(.interactively)
                .refreshable { if !gallery { await refresh(manual: true) } }
            }
            .lanReadPage()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(sizeClass == .compact ? .hidden : .automatic, for: .navigationBar)
            .sheet(isPresented: $showingAbout) { about }
        }
        .task { await refresh(manual: false) }
        .onChange(of: gallery) { _ in
            filter.query = ""
            showingSearch = false
        }
        .onChange(of: scenePhase) { phase in
            if phase == .background {
                filter.query = ""
                showingSearch = false
            }
        }
    }

    private func refresh(manual: Bool) async {
        guard !loading else { return }
        loading = true
        defer { loading = false }
        do {
            let updated = try await JournalCatalog.refresh()
            guard !Task.isCancelled else { return }
            catalog = updated
            if !updated.sources.contains(where: { $0.topic == filter.topic }) { filter.topic = nil }
            refreshFailed = false
        } catch {
            if manual && !Task.isCancelled { refreshFailed = true }
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            HStack(spacing: 0) {
                Text("tab.journal")
                    .font(.system(.largeTitle, design: .serif, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 4)
                Button {
                    showingSearch.toggle()
                    if !showingSearch { filter.query = "" }
                    searching = showingSearch
                } label: {
                    Image(systemName: showingSearch ? "xmark" : "magnifyingglass")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(showingSearch ? Text("common.close") : Text("journal.search"))
                .accessibilityIdentifier("journal.search.toggle")

                Button {
                    filter.savedOnly.toggle()
                    if filter.savedOnly {
                        filter.topic = nil
                        filter.kind = nil
                        filter.followingOnly = false
                        filter.popularOnly = false
                        filter.query = ""
                    }
                } label: {
                    Image(systemName: filter.savedOnly ? "bookmark.fill" : "bookmark")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(Text("journal.saved"))
                .accessibilityAddTraits(filter.savedOnly ? .isSelected : [])
                .accessibilityIdentifier("journal.saved")

                Button { showingAbout = true } label: {
                    Image(systemName: "info.circle").frame(width: 44, height: 44)
                }
                .accessibilityLabel(Text("journal.about"))
                .accessibilityIdentifier("journal.about")
            }
            .font(.title3)
            Picker("tab.journal", selection: $gallery) {
                Text("journal.columns").tag(false)
                Text("journal.gallery").tag(true)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("journal.sections")

            if showingSearch {
                HStack {
                    Image(systemName: "magnifyingglass").accessibilityHidden(true)
                    TextField(gallery ? "journal.search.gallery" : "journal.search.columns", text: $filter.query)
                        .textInputAutocapitalization(.never).disableAutocorrection(true)
                        .focused($searching).submitLabel(.search)
                        .onSubmit { searching = false }
                        .privacySensitive()
                        .accessibilityIdentifier("journal.search.field")
                    if !filter.query.isEmpty {
                        Button { filter.query = "" } label: {
                            Image(systemName: "xmark.circle.fill").frame(width: 36, height: 44)
                        }
                        .accessibilityLabel(Text("recommendations.clear_search"))
                    }
                }
                .font(.subheadline)
                .padding(.horizontal, 12).frame(minHeight: 44)
                .lanReadControlSurface()
            }

            if filter.savedOnly {
                Button { filter.savedOnly = false } label: {
                    Label("journal.saved", systemImage: "xmark.circle.fill")
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 14).padding(.vertical, 7)
                        .background(LanReadColors.selection, in: Capsule())
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel(Text("journal.showAll"))
            }
        }
    }

    private var scope: Binding<String> {
        Binding(get: {
            filter.followingOnly ? "following" : filter.topic?.rawValue ?? "all"
        }, set: { value in
            filter.followingOnly = value == "following"
            filter.topic = JournalSource.Topic(rawValue: value)
        })
    }

    private var topicBar: some View {
        let topics = Set(catalog.sources.map(\.topic))
        let options = ["all", "following"] + JournalSource.Topic.allCases.filter(topics.contains).map(\.rawValue)
        return HStack(spacing: 8) {
            JournalTopicBar(options: options, selection: scope, title: { key in
                if let topic = JournalSource.Topic(rawValue: key) { return topic.title }
                return LocalizationHelper.localizedString(key == "all" ? "common.all" : "journal.following")
            }, identifier: { "journal.topic." + $0 })
            Menu {
                Toggle("journal.popular", isOn: $filter.popularOnly)
                    .accessibilityIdentifier("journal.popular")
                Picker("journal.order", selection: $filter.activeOrder) {
                    ForEach(JournalCatalog.Order.allCases, id: \.self) { order in
                        if order != .approval || catalog.sources.contains(where: { $0.approval != nil }) {
                            Text(LocalizedStringKey("journal.order." + order.rawValue)).tag(order)
                        }
                    }
                }
                Picker("journal.kind", selection: $filter.kind) {
                    Text("common.all").tag(nil as JournalSource.Kind?)
                    Text("journal.kind.newsletter").tag(JournalSource.Kind?.some(.newsletter))
                    Text("journal.kind.blog").tag(JournalSource.Kind?.some(.blog))
                }
            } label: {
                Image(systemName: !filter.popularOnly && filter.kind == nil && filter.order == nil
                      ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                    .font(.title3).frame(width: 44, height: 44)
            }
            .accessibilityLabel(Text("journal.filters"))
            .accessibilityIdentifier("journal.filters")
        }
    }

    @ViewBuilder
    private func columns(width: CGFloat) -> some View {
        let current = library
        let sources = catalog.matching(filter, library: current)
        topicBar
        if filter.popularOnly || filter.kind != nil || filter.order != nil {
            Button {
                filter.popularOnly = false
                filter.order = nil
                filter.kind = nil
            } label: {
                HStack {
                    if filter.popularOnly { Text("journal.popular") }
                    if let kind = filter.kind { Text(verbatim: kind.title) }
                    if filter.order != nil { Text(LocalizedStringKey("journal.order." + filter.activeOrder.rawValue)) }
                    Image(systemName: "xmark.circle.fill")
                }
                .font(.subheadline)
            }
        }
        if refreshFailed {
            Label("journal.cached", systemImage: "wifi.exclamationmark")
                .font(.footnote).foregroundStyle(LanReadColors.secondary)
        }
        if sources.isEmpty {
            empty
        } else {
            let count = width >= 730 && !typeSize.isAccessibilitySize ? 2 : 1
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 18, alignment: .top), count: count),
                      spacing: 16) {
                ForEach(sources) { source in
                    JournalColumn(
                        source: source, followed: current.following.contains(source.id),
                        saved: Set((current.bookmarks[source.id] ?? []).map(\.id)),
                        showAll: filter.savedOnly || !filter.query.isEmpty,
                        follow: { editLibrary { $0.toggleFollow(source.id) } },
                        bookmark: { article in editLibrary { $0.toggleBookmark(article, in: source.id) } }
                    )
                }
            }
        }
    }

    private var empty: some View {
        VStack(spacing: 14) {
            Image(systemName: filter.savedOnly ? "bookmark" : "newspaper")
                .font(.largeTitle).foregroundStyle(LanReadColors.secondary)
            if catalog.sources.isEmpty {
                Text("journal.unavailable")
            } else if filter.query.isEmpty && !filter.popularOnly && filter.kind == nil && filter.topic == nil && !filter.followingOnly && filter.savedOnly {
                Text("journal.empty.saved")
            } else if filter.query.isEmpty && filter.followingOnly && library.following.isEmpty {
                Text("journal.empty.following")
            } else {
                Text("journal.empty.results")
            }
            if !catalog.sources.isEmpty {
                Button("journal.showAll") { filter = JournalCatalog.Filter() }
                    .frame(minHeight: 44)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 50)
    }

    private var about: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("journal.about.selection")
                    Text("journal.about.links")
                    Text("journal.about.privacy")
                    if let email = URL(string: "mailto:" + GuideRights.email) {
                        Link(destination: email) { Label("journal.report", systemImage: "envelope") }
                    }
                }
                .frame(maxWidth: 640, alignment: .leading).padding(24)
            }
            .lanReadPage()
            .navigationTitle("journal.about")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("common.done") { showingAbout = false } }
        }
        .presentationDetents([.medium, .large])
    }
}

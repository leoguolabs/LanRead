import SwiftUI

struct BookMapView: View {
    @Binding private var onlineMap: BookMap?
    let language: AppLanguage
    let showBook: (RecommendedBook) -> Void

    @State private var selection: RecommendedBook?
    @State private var topic: BookMap.Topic?
    @State private var bundledMap: BookMap?
    @State private var archivedMap: BookMap?
    @State private var query = ""
    @State private var matches: [RecommendedBook]?
    @State private var region: BookMap.Region?
    @State private var focusRevision = 0
    @State private var fullscreen = false
    @State private var failed = false
    @State private var attempt = 0
    @FocusState private var searching: Bool
    private var copy: BooklistCopy { BooklistCopy(language: language) }
    private var map: BookMap? { onlineMap ?? bundledMap }
    private var visible: BookMap? {
        if let selection, map?.indices[selection.id] == nil { return archivedMap }
        return map
    }

    init(map: Binding<BookMap?>, initialFocus: RecommendedBook?, language: AppLanguage,
         showBook: @escaping (RecommendedBook) -> Void) {
        _onlineMap = map
        _selection = State(initialValue: initialFocus)
        self.language = language
        self.showBook = showBook
    }

    private struct Request: Equatable {
        let focus: String?
        let attempt: Int
        let online: Bool
    }

    var body: some View {
        VStack(spacing: 10) {
            if !fullscreen { searchField }
            if failed {
                Button("recommendations.offline") { attempt += 1 }
                Spacer()
            } else if !query.isEmpty {
                if let matches {
                    if matches.isEmpty { Text(verbatim: copy["mapNoResults"]).foregroundStyle(LanReadColors.secondary) }
                    bookList(matches)
                } else {
                    ProgressView().frame(maxHeight: .infinity)
                }
            } else if let visible {
                if !fullscreen { controls(visible) }
                sky(visible)
            } else {
                ProgressView().frame(maxHeight: .infinity)
            }
        }
        .padding(.horizontal, fullscreen ? 0 : 16)
        .padding(.top, fullscreen ? 0 : 8)
        .lanReadPage()
        .overlay(alignment: .topTrailing) {
            if fullscreen { fullscreenButton }
        }
        .overlay(alignment: .topLeading) {
            if fullscreen && selection != nil {
                Button { select(nil) } label: {
                    Label(copy["mapBack"], systemImage: "arrow.uturn.backward")
                        .font(.subheadline.weight(.medium)).frame(minHeight: 44).padding(.horizontal, 12)
                }
                .foregroundStyle(.white).background(.black.opacity(0.72), in: Capsule()).padding(8)
                .accessibilityIdentifier("bookMap.reset")
            }
        }
        .navigationTitle(copy["view.map"])
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(fullscreen ? .hidden : .visible, for: .navigationBar)
        .toolbar(fullscreen ? .hidden : .automatic, for: .tabBar)
        .statusBarHidden(fullscreen)
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
            query = ""
            matches = nil
        }
        .task(id: attempt) {
            guard onlineMap == nil else { return }
            failed = false
            async let latest = RecommendationAPI.live.bookMap()
            if bundledMap == nil {
                let preview = try? await RecommendationAPI.bundledBookMap()
                guard !Task.isCancelled else { return }
                bundledMap = preview
            }
            do {
                let graph = try await latest
                try Task.checkCancellation()
                if let id = selection?.id, let updated = graph.indices[id] {
                    if let previous = bundledMap?.indices[id],
                       bundledMap?.stars[previous].point != graph.stars[updated].point {
                        focusRevision += 1
                    }
                    selection = graph.books[updated]
                }
                onlineMap = graph
                bundledMap = nil
                region = topic.map(graph.region)
            } catch {
                if !Task.isCancelled && visible == nil { failed = true }
            }
        }
        .task(id: Request(focus: selection?.id, attempt: attempt, online: onlineMap != nil)) {
            guard let selection, let onlineMap, onlineMap.indices[selection.id] == nil else { return }
            failed = false
            do {
                let local = try await BookMap.localMap(for: selection)
                try Task.checkCancellation()
                archivedMap = local
            } catch {
                if !Task.isCancelled {
                    failed = true
                    DebugLogger.warning("Book map: \(error.localizedDescription)")
                }
            }
        }
        .task(id: Request(focus: map == nil ? nil : query, attempt: attempt, online: onlineMap != nil)) {
            matches = nil
            guard let map, !query.isEmpty else { return }
            let result = await map.search(query)
            if !Task.isCancelled { matches = result }
        }
    }

    private func sky(_ graph: BookMap) -> some View {
        GeometryReader { geometry in
            VStack(spacing: 10) {
                BookSky(map: graph, focus: selection?.id, topic: topic, bounds: region?.bounds,
                        copy: copy, fullscreen: fullscreen) { book in
                    if selection?.id == book.id { showBook(book) } else { select(book) }
                }
                .id(focusRevision)
                .frame(height: fullscreen ? nil : max(150, geometry.size.height * (selection == nil ? 0.67 : 0.48)))
                .overlay(alignment: .topTrailing) {
                    if !fullscreen { fullscreenButton }
                }
                if !fullscreen { bookPanel(graph) }
            }
        }
    }

    private var fullscreenButton: some View {
        Button {
            searching = false
            fullscreen.toggle()
        } label: {
            Image(systemName: fullscreen ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                .font(.body.weight(.semibold)).frame(width: 44, height: 44)
                .foregroundStyle(.white).background(.black.opacity(0.72), in: Circle()).padding(8)
        }
        .accessibilityLabel(Text(verbatim: copy[fullscreen ? "mapExitFullscreen" : "mapFullscreen"]))
        .accessibilityIdentifier(fullscreen ? "bookMap.exitFullscreen" : "bookMap.fullscreen")
    }

    private var searchField: some View {
        HStack {
            Image(systemName: "magnifyingglass")
            TextField(copy["mapPrompt"], text: $query)
                .focused($searching).autocorrectionDisabled().textInputAutocapitalization(.never)
                .privacySensitive()
                .accessibilityIdentifier("bookMap.search")
            if !query.isEmpty {
                Button { query = "" } label: { Image(systemName: "xmark.circle.fill") }
                    .accessibilityLabel(Text("recommendations.clear_search"))
            }
        }
        .padding(.horizontal, 12).frame(minHeight: 44).lanReadControlSurface()
    }

    @ViewBuilder private func bookPanel(_ visible: BookMap) -> some View {
        if let selection {
            Button { showBook(selection) } label: {
                HStack(spacing: 12) {
                    RecommendationBookCover(book: selection, title: selection.displayTitle(in: language))
                        .frame(width: 42, height: 60)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: selection.displayTitle(in: language)).font(.headline).lineLimit(2)
                        Text(verbatim: selection.authors.joined(separator: " · ")).font(.caption)
                            .foregroundStyle(LanReadColors.secondary).lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("bookMap.detail." + selection.id)
            let related = visible.related(to: selection.id)
            Text(verbatim: copy[related.isEmpty ? "mapEmpty" : "mapConnected"])
                .font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, alignment: .leading)
            bookList(related)
        } else {
            Text(verbatim: copy["mapIntro"]).font(.caption).foregroundStyle(LanReadColors.secondary)
            bookList(region?.books ?? visible.books)
        }
    }

    private func controls(_ graph: BookMap) -> some View {
        HStack {
            if selection != nil {
                Button { select(nil) } label: { Label(copy["mapBack"], systemImage: "arrow.uturn.backward") }
                    .accessibilityIdentifier("bookMap.reset")
            } else {
                Menu {
                    Button(copy["all"]) { filter(nil) }
                    ForEach(BookMap.Topic.allCases, id: \.self) { group in
                        Button(copy["map." + group.rawValue]) { filter(group) }
                    }
                } label: {
                    Label(topic.map { copy["map." + $0.rawValue] } ?? copy["all"], systemImage: "line.3.horizontal.decrease.circle")
                }
                .accessibilityIdentifier("bookMap.topics")
            }
            Spacer()
            Text(verbatim: copy["mapStats"]
                .replacingOccurrences(of: "{books}", with: (region?.books.count ?? graph.books.count).formatted(.number.locale(language.locale)))
                .replacingOccurrences(of: "{links}", with: (region?.linkCount ?? graph.linkCount).formatted(.number.locale(language.locale))))
                .font(.caption.monospacedDigit()).foregroundStyle(LanReadColors.secondary)
                .accessibilityIdentifier("bookMap.stats")
        }
        .font(.subheadline.weight(.medium))
    }

    private func bookList(_ books: [RecommendedBook]) -> some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(books) { book in
                    Button { select(book) } label: {
                        HStack {
                            Circle().fill(BookMap.Topic(book: book).color).frame(width: 9, height: 9)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(verbatim: book.displayTitle(in: language)).font(.subheadline.weight(.medium))
                                Text(verbatim: book.authors.joined(separator: " · ")).font(.caption)
                                    .foregroundStyle(LanReadColors.secondary).lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "scope").foregroundStyle(LanReadColors.accent)
                        }
                        .padding(.vertical, 9).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).accessibilityIdentifier("bookMap.focus." + book.id)
                    .overlay(alignment: .bottom) { Divider() }
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .id(selection?.id ?? topic?.rawValue)
    }

    private func filter(_ group: BookMap.Topic?) {
        guard let map, topic != group else { return }
        topic = group
        region = group.map(map.region)
        focusRevision += 1
    }

    private func select(_ book: RecommendedBook?) {
        failed = false
        searching = false
        query = ""
        topic = nil
        region = nil
        selection = book
        archivedMap = nil
        focusRevision += 1
    }
}

private extension BookMap.Topic {
    var color: Color {
        switch self {
        case .fiction: return Color(red: 0.98, green: 0.61, blue: 0.67)
        case .humanities: return Color(red: 0.98, green: 0.81, blue: 0.48)
        case .mind: return Color(red: 0.73, green: 0.64, blue: 0.98)
        case .business: return Color(red: 0.99, green: 0.60, blue: 0.37)
        case .science: return Color(red: 0.42, green: 0.87, blue: 0.79)
        case .tech: return Color(red: 0.46, green: 0.74, blue: 1)
        }
    }
}

private struct BookSky: View {
    let map: BookMap
    let focus: Int?
    let topic: BookMap.Topic?
    let bounds: CGRect?
    let copy: BooklistCopy
    let fullscreen: Bool
    let select: (RecommendedBook) -> Void

    @State private var zoom: CGFloat
    @State private var pan: CGSize
    @GestureState private var drag: CGSize = .zero
    @GestureState private var pinch: CGFloat = 1

    init(map: BookMap, focus: String?, topic: BookMap.Topic?, bounds: CGRect?, copy: BooklistCopy,
         fullscreen: Bool, select: @escaping (RecommendedBook) -> Void) {
        self.map = map
        self.focus = focus.flatMap { map.indices[$0] }
        self.topic = topic
        self.bounds = bounds
        self.copy = copy
        self.fullscreen = fullscreen
        self.select = select
        if let index = self.focus, !map.isLocal {
            let point = map.stars[index].point
            _zoom = State(initialValue: 8)
            _pan = State(initialValue: CGSize(width: (0.5 - point.x) * 8, height: (0.5 - point.y) * 8))
        } else {
            _zoom = State(initialValue: 1)
            _pan = State(initialValue: .zero)
        }
    }

    private func bounded(_ value: CGFloat) -> CGFloat { min(16, max(1, value)) }

    private struct Projection {
        var points = [Int: CGPoint]()
        var order = [Int]()
        var connected = Set<Int>()
    }

    private func project(in size: CGSize) -> Projection {
        let scale = bounded(zoom * pinch)
        let limit = (scale - 1) / 2 + 0.35
        let dx = max(-limit * size.width, min(limit * size.width, pan.width * size.width * scale / zoom + drag.width))
        let dy = max(-limit * size.height, min(limit * size.height, pan.height * size.height * scale / zoom + drag.height))
        let screen = CGRect(origin: .zero, size: size)
        var result = Projection()
        if let focus { result.connected = Set(map.neighbors[focus]) }
        var background = [Int]()
        for index in map.stars.indices {
            let star = map.stars[index]
            if let topic, star.topic != topic { continue }
            if star.minZoom > scale {
                guard let focus, index == focus || result.connected.contains(index) else { continue }
            }
            var point = star.point
            if let bounds, bounds.width > 0, bounds.height > 0 {
                point.x = 0.05 + 0.9 * (point.x - bounds.minX) / bounds.width
                point.y = 0.05 + 0.9 * (point.y - bounds.minY) / bounds.height
            }
            let x = size.width * (0.5 + (point.x - 0.5) * scale) + dx
            let y = size.height * (0.5 + (point.y - 0.5) * scale) + dy
            let location = CGPoint(x: x, y: y)
            guard screen.contains(location) else { continue }
            result.points[index] = location
            if index == focus { result.order.insert(index, at: 0) }
            else if result.connected.contains(index) { result.order.append(index) }
            else { background.append(index) }
        }
        result.order += background
        return result
    }

    private struct Caption {
        let book: RecommendedBook
        let text: String
        let frame: CGRect
    }

    private func captions(at stars: Projection, in size: CGSize) -> [Caption] {
        var labels = [Caption]()
        let bounds = CGRect(origin: .zero, size: size)
        let bottom: CGFloat = fullscreen ? 96 : 54
        let controls = CGRect(x: size.width - 146, y: size.height - bottom, width: 146, height: bottom)
        let expand = CGRect(x: size.width - 60, y: 0, width: 60, height: 60)
        let font = UIFont.systemFont(ofSize: 11, weight: .semibold)
        let limit = copy.language.isChinese ? 9 : 17
        let maxLabels = max(4, min(20, Int(size.width * size.height / 18_000)))
        let focusArea = focus.flatMap { stars.points[$0] }.map {
            CGRect(x: $0.x - 15, y: $0.y - 15, width: 30, height: 30)
        }
        for index in stars.order {
            guard let point = stars.points[index] else { continue }
            let book = map.books[index]
            let title = book.displayTitle(in: copy.language)
            let text = title.count > limit ? String(title.prefix(limit)) + "…" : title
            let measure = (text as NSString).size(withAttributes: [.font: font])
            let width = ceil(measure.width) + 10
            let height = ceil(measure.height) + 5
            let x = min(size.width - width - 4, max(4, point.x - width / 2))
            let offset: CGFloat = index == focus ? 17 : 10
            let y = point.y > height + offset + 2 ? point.y - height - offset : point.y + offset
            let box = CGRect(x: x, y: y, width: width, height: height)
            if index != focus, let focusArea, focusArea.intersects(box) { continue }
            guard bounds.contains(box), !expand.intersects(box), !controls.intersects(box),
                  !fullscreen || box.minY > 98, !labels.contains(where: { $0.frame.intersects(box) }) else { continue }
            labels.append(Caption(book: book, text: text, frame: box))
            if labels.count == maxLabels { break }
        }
        return labels
    }

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let stars = project(in: size)
            let labels = captions(at: stars, in: size)
            Canvas { context, size in
                var lines = Path()
                var highlighted = Path()
                for index in stars.order {
                    guard let a = stars.points[index] else { continue }
                    for other in map.neighbors[index] where other > index {
                        guard let b = stars.points[other] else { continue }
                        if index == focus || other == focus {
                            highlighted.move(to: a)
                            highlighted.addLine(to: b)
                        } else {
                            lines.move(to: a)
                            lines.addLine(to: b)
                        }
                    }
                }
                context.stroke(lines, with: .color(.white.opacity(focus == nil ? 0.19 : 0.08)), lineWidth: 0.65)
                context.stroke(highlighted, with: .color(.white.opacity(0.8)), lineWidth: 1)
                for index in stars.order.reversed() {
                    guard let point = stars.points[index] else { continue }
                    let star = map.stars[index]
                    let dim = focus != nil && index != focus && !stars.connected.contains(index)
                    let color = star.topic.color.opacity(dim ? 0.4 : 1)
                    let radius: CGFloat = index == focus ? 6 : star.radius
                    let dot = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: dot.insetBy(dx: -3, dy: -3)), with: .color(color.opacity(0.14)))
                    context.fill(Path(ellipseIn: dot), with: .color(color))
                    if index == focus {
                        context.stroke(Path(ellipseIn: dot.insetBy(dx: -7, dy: -7)), with: .color(color), lineWidth: 1.5)
                    }
                }
                for label in labels {
                    let text = Text(verbatim: label.text).font(.system(size: 11, weight: .semibold)).foregroundColor(.white)
                    context.fill(Path(roundedRect: label.frame, cornerRadius: 4), with: .color(.black.opacity(0.85)))
                    context.draw(text, at: CGPoint(x: label.frame.midX, y: label.frame.midY))
                }
            }
            .background(Color(red: 0.045, green: 0.085, blue: 0.16))
            .contentShape(Rectangle())
            .gesture(SpatialTapGesture().onEnded { tap in
                if let caption = labels.first(where: { $0.frame.contains(tap.location) }) {
                    select(caption.book)
                    return
                }
                var nearest: RecommendedBook?
                var distance: CGFloat = 22
                for index in stars.order {
                    guard let location = stars.points[index] else { continue }
                    let delta = hypot(location.x - tap.location.x, location.y - tap.location.y)
                    if delta < distance {
                        nearest = map.books[index]
                        distance = delta
                    }
                }
                if let nearest { select(nearest) }
            })
            .simultaneousGesture(DragGesture().updating($drag) { value, state, _ in
                state = value.translation
            }.onEnded { value in
                guard size.width > 0, size.height > 0 else { return }
                let limit = (zoom - 1) / 2 + 0.35
                pan.width = max(-limit, min(limit, pan.width + value.translation.width / size.width))
                pan.height = max(-limit, min(limit, pan.height + value.translation.height / size.height))
            })
            .simultaneousGesture(MagnificationGesture().updating($pinch) { value, state, _ in
                state = value
            }.onEnded { changeZoom(zoom * $0) })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: copy["mapLabel"]))
            .accessibilityValue(Text(Double(zoom), format: .percent.precision(.fractionLength(0))))
            .accessibilityIdentifier("bookMap.sky")
            .clipShape(RoundedRectangle(cornerRadius: fullscreen ? 0 : 14))
        }
        .ignoresSafeArea(.container, edges: fullscreen ? .all : [])
        .overlay(alignment: .bottomTrailing) {
            HStack(spacing: 0) {
                control("minus", "mapZoomOut") { changeZoom(zoom / 1.6) }
                control("arrow.counterclockwise", "mapReset") {
                    zoom = 1
                    pan = .zero
                }
                control("plus", "mapZoomIn") { changeZoom(zoom * 1.6) }
            }
            .foregroundStyle(.white).background(.black.opacity(0.7), in: Capsule()).padding(6)
        }
    }

    private func changeZoom(_ value: CGFloat) {
        let next = bounded(value)
        let limit = (next - 1) / 2 + 0.35
        pan.width = max(-limit, min(limit, pan.width * next / zoom))
        pan.height = max(-limit, min(limit, pan.height * next / zoom))
        zoom = next
    }

    private func control(_ symbol: String, _ key: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.subheadline.weight(.medium)).frame(width: 42, height: 42)
        }
        .accessibilityLabel(Text(verbatim: copy[key]))
        .accessibilityIdentifier("bookMap." + key)
    }
}

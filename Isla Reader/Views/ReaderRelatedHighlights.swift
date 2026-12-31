import SwiftUI

struct ReaderRelatedHighlights: View {
    let index: RelatedHighlightIndex
    let pageText: String

    @State private var matchedPage = ""
    @State private var matches: [RelatedHighlightIndex.Match] = []
    @State private var showingMatches = false
    @State private var sheetHeight: PresentationDetent = .medium

    var body: some View {
        ZStack {
            if !matches.isEmpty && pageText == matchedPage {
                Button {
                    sheetHeight = .medium
                    showingMatches = true
                } label: {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 4) {
                            Image(systemName: "bolt.fill")
                            Text("recall.title")
                            Text(matches.count, format: .number).monospacedDigit()
                        }
                        HStack(spacing: 4) {
                            Image(systemName: "bolt.fill")
                            Text(matches.count, format: .number).monospacedDigit()
                        }
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(LanReadColors.accent)
                    .frame(maxWidth: 94)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(LanReadColors.accent.opacity(0.1), in: Capsule())
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("recall.title"))
                .accessibilityValue(Text(matches.count, format: .number))
                .accessibilityHint(Text("recall.related"))
                .accessibilityIdentifier("reader.related")
            }
        }
        .task(id: pageText) {
            let found = await index.matches(for: pageText)
            guard !Task.isCancelled else { return }
            matches = found
            matchedPage = pageText
        }
        .sheet(isPresented: $showingMatches) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(matches) { match in
                            let keyword = match.terms.first ?? ""
                            NavigationLink {
                                ReadingPassageView(passage: match.passage, term: keyword, allowsReading: false)
                                    .toolbar { closeAction }
                                    .onAppear { sheetHeight = .large }
                            } label: {
                                VStack(alignment: .leading, spacing: 0) {
                                    Label(match.terms.joined(separator: " · "), systemImage: "bolt.fill")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(LanReadColors.accent)
                                        .padding(.top, 14)
                                    ReadingPassageRow(passage: match.passage, term: keyword)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("reader.related.match")
                            Divider()
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .lanReadPage()
                .navigationTitle("recall.title")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { closeAction }
            }
            .presentationDetents([.medium, .large], selection: $sheetHeight)
            .presentationDragIndicator(.visible)
        }
    }

    private var closeAction: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button("recall.return") { showingMatches = false }
                .accessibilityIdentifier("reader.related.return")
        }
    }
}

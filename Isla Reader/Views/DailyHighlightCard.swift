import CoreData
import SwiftUI

struct DailyHighlightCard: View {
    let highlights: [Highlight]

    @Environment(\.scenePhase) private var scenePhase
    @State private var review = DailyHighlightReview()
    @State private var preview: ReadingPassage?
    @State private var browsingIndex: Int?

    private var candidates: [DailyHighlightReview.Candidate] {
        highlights.map { .init(id: $0.id, book: $0.book.id, createdAt: $0.createdAt) }
    }

    private var selected: Highlight? {
        let selectedID = browsingIndex.flatMap { review.ids.indices.contains($0) ? review.ids[$0] : nil }
        guard let id = selectedID ?? review.current else { return nil }
        return highlights.first { $0.id == id }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !review.ids.isEmpty {
                HStack(spacing: 8) {
                    Label("daily.title", systemImage: "quote.opening").font(.headline)
                    Spacer(minLength: 0)
                    Text("\(review.completed.count) / \(review.ids.count)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(LanReadColors.secondary)
                        .accessibilityIdentifier("daily.count")
                    if let selected {
                        PassageShareButton(highlight: selected)
                    }
                }
                .frame(minHeight: 44)
                if let selected {
                    passage(selected)
                } else if review.finished {
                    HStack {
                        Label("daily.completed", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(LanReadColors.success)
                            .accessibilityIdentifier("daily.completed")
                        Spacer()
                        Button("daily.review_again") { browsingIndex = 0 }
                            .accessibilityIdentifier("daily.browse")
                            .frame(minHeight: 44)
                    }
                    .font(.subheadline)
                }
            }
        }
        .padding(.horizontal, review.ids.isEmpty ? 0 : 16)
        .padding(.vertical, review.ids.isEmpty ? 0 : 8)
        .background(LanReadColors.surface, in: RoundedRectangle(cornerRadius: 12))
        .privacySensitive()
        .sheet(item: $preview) { passage in
            NavigationStack { ReadingPassageView(passage: passage) }
        }
        .onAppear { refresh() }
        .onChange(of: candidates) { _ in refresh() }
        .onChange(of: scenePhase) { phase in
            if phase == .active { refresh() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in refresh() }
    }

    @ViewBuilder
    private func passage(_ highlight: Highlight) -> some View {
        let passage = ReadingPassage(highlight, language: AppSettings.shared.language.resolved())
        Button { preview = passage } label: {
            ReadingPassageRow(passage: passage, term: "")
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("passage.preview"))
        .accessibilityIdentifier("daily.preview")
        Divider()
        HStack(spacing: 12) {
            if let browsingIndex {
                Button("common.close") { self.browsingIndex = nil }
                Spacer()
                if review.ids.count > 1 {
                    nextButton { self.browsingIndex = (browsingIndex + 1) % review.ids.count }
                }
            } else {
                if review.pending.count > 1 {
                    nextButton {
                        review.advance()
                        save()
                    }
                }
                Spacer(minLength: 0)
                Button("daily.later") {
                    review.respond(revisit: true)
                    save()
                }
                .accessibilityIdentifier("daily.later")
                .frame(minHeight: 44)
                Button {
                    review.respond(revisit: false)
                    save()
                } label: {
                    Label("daily.remembered", systemImage: "checkmark")
                        .fontWeight(.semibold)
                }
                .foregroundStyle(LanReadColors.success)
                .accessibilityIdentifier("daily.remembered")
                .frame(minHeight: 44)
            }
        }
        .font(.subheadline)
        .multilineTextAlignment(.center)
    }

    private func nextButton(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: "arrow.right.circle")
                .font(.title3)
                .frame(width: 44, height: 44)
        }
        .accessibilityLabel(Text("daily.next"))
        .accessibilityIdentifier("daily.next")
    }

    private func refresh() {
        var updated = DailyHighlightReview()
        if let data = UserDefaults.standard.data(forKey: DailyHighlightReview.storageKey),
           let saved = try? JSONDecoder().decode(DailyHighlightReview.self, from: data) {
            updated = saved
        }
        updated.refresh(candidates)
        if review.ids != updated.ids || !updated.finished { browsingIndex = nil }
        review = updated
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(review) {
            UserDefaults.standard.set(data, forKey: DailyHighlightReview.storageKey)
        }
    }
}

import SwiftUI

struct SummarySkimmingSwipeTransition {
    static let minimumHorizontalDistance: CGFloat = 8
    static let completionDistanceFraction: CGFloat = 0.12
    static let completionVelocity: CGFloat = 150

    static func isHorizontalLeftDrag(_ translation: CGSize) -> Bool {
        translation.width < 0 &&
            abs(translation.width) > abs(translation.height) &&
            abs(translation.width) >= minimumHorizontalDistance
    }

    static func offset(for translation: CGSize, containerWidth: CGFloat) -> CGFloat {
        min(0, max(-containerWidth, translation.width))
    }

    static func shouldComplete(
        translation: CGSize,
        predictedEndTranslation: CGSize,
        containerWidth: CGFloat
    ) -> Bool {
        guard isHorizontalLeftDrag(translation), containerWidth > 0 else { return false }

        let projectedVelocity = predictedEndTranslation.width - translation.width
        return abs(translation.width) > containerWidth * completionDistanceFraction ||
            projectedVelocity < -completionVelocity
    }
}

struct SummarySkimmingContainer: View {
    @ObservedObject var book: Book
    let onCloseSummary: () -> Void

    @State private var dragOffset: CGFloat = 0
    @State private var dragAxis: DragAxis?
    @State private var containerWidth: CGFloat = 0
    @State private var isSkimmingVisible = false
    @State private var isSkimmingPresented = false
    @State private var isAnimatingTransition = false

    private enum DragAxis: Equatable {
        case horizontal
        case rejected
    }

    private var isSummaryReadyForSkimming: Bool {
        AISummaryService.shared.cachedSummary(for: book, includingOutdated: true) != nil
    }

    var body: some View {
        ZStack(alignment: .leading) {
            summaryNavigation
                .offset(x: isSkimmingPresented ? -containerWidth : dragOffset)
                .allowsHitTesting(!isSkimmingPresented && !isAnimatingTransition)

            if isSkimmingVisible || isSkimmingPresented {
                SkimmingModeView(
                    book: book,
                    isActive: isSkimmingPresented,
                    onClose: closeSkimmingMode
                )
                .offset(x: isSkimmingPresented ? 0 : containerWidth + dragOffset)
                .shadow(color: .black.opacity(0.3), radius: 12, x: -5, y: 0)
                .allowsHitTesting(isSkimmingPresented && !isAnimatingTransition)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("skimming.mode.screen")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .background {
            GeometryReader { geometry in
                Color.clear
                    .onAppear { containerWidth = max(geometry.size.width, 1) }
                    .onChange(of: geometry.size.width) { newWidth in
                        containerWidth = max(newWidth, 1)
                        configureSummaryPanGesture()
                    }
            }
        }
        .onAppear {
            configureSummaryPanGesture()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                configureSummaryPanGesture()
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("summary.skimming.transition.container")
        .achievementCelebrationHost(priority: 10)
        .onChange(of: isSummaryReadyForSkimming) { _ in
            configureSummaryPanGesture()
        }
        .onChange(of: isSkimmingPresented) { _ in
            configureSummaryPanGesture()
        }
        .onChange(of: isAnimatingTransition) { _ in
            configureSummaryPanGesture()
        }
        .onDisappear {
            SummarySkimmingPanGestureController.shared.uninstall()
        }
    }

    private var summaryNavigation: some View {
        NavigationStack {
            AISummaryView(book: book, onOpenSkimmingMode: presentSkimmingMode)
                .navigationTitle(book.displayTitle)
#if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
#endif
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button(action: onCloseSummary) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title2)
                                .foregroundColor(LanReadColors.secondary)
                        }
                        .accessibilityIdentifier("ai.summary.close")
                    }
                }
        }
    }

    private func configureSummaryPanGesture() {
        SummarySkimmingPanGestureController.shared.install(
            isEnabled: isSummaryReadyForSkimming &&
                !isSkimmingPresented &&
                !isAnimatingTransition,
            onChanged: { translation in
                handleSkimmingSwipeChanged(
                    translation,
                    containerWidth: max(containerWidth, 1)
                )
            },
            onEnded: { translation, predictedEndTranslation in
                handleSkimmingSwipeEnded(
                    translation,
                    predictedEndTranslation: predictedEndTranslation,
                    containerWidth: max(containerWidth, 1)
                )
            },
            onCancelled: cancelActiveSkimmingGesture
        )
    }

    private func cancelActiveSkimmingGesture() {
        let wasDraggingHorizontally = dragAxis == .horizontal
        dragAxis = nil
        if wasDraggingHorizontally {
            cancelSkimmingTransition()
        }
    }

    private func handleSkimmingSwipeChanged(
        _ translation: CGSize,
        containerWidth: CGFloat
    ) {
        guard isSummaryReadyForSkimming else { return }
        guard !isSkimmingPresented, !isAnimatingTransition else { return }

        if dragAxis == nil {
            if translation.width < 0 && abs(translation.width) > abs(translation.height) {
                dragAxis = .horizontal
            } else {
                dragAxis = .rejected
            }
        }
        guard dragAxis == .horizontal else { return }

        isSkimmingVisible = true
        dragOffset = SummarySkimmingSwipeTransition.offset(
            for: translation,
            containerWidth: containerWidth
        )
    }

    private func handleSkimmingSwipeEnded(
        _ translation: CGSize,
        predictedEndTranslation: CGSize,
        containerWidth: CGFloat
    ) {
        defer { dragAxis = nil }
        if dragAxis == nil,
           SummarySkimmingSwipeTransition.isHorizontalLeftDrag(translation) {
            dragAxis = .horizontal
            isSkimmingVisible = true
            dragOffset = SummarySkimmingSwipeTransition.offset(
                for: translation,
                containerWidth: containerWidth
            )
        }
        guard dragAxis == .horizontal else { return }

        if SummarySkimmingSwipeTransition.shouldComplete(
            translation: translation,
            predictedEndTranslation: predictedEndTranslation,
            containerWidth: containerWidth
        ) {
            completeSkimmingTransition(containerWidth: containerWidth)
        } else {
            cancelSkimmingTransition()
        }
    }

    private func presentSkimmingMode() {
        guard isSummaryReadyForSkimming else { return }
        guard !isSkimmingPresented, !isAnimatingTransition else { return }

        isSkimmingVisible = true
        DispatchQueue.main.async {
            completeSkimmingTransition(containerWidth: max(containerWidth, 1))
        }
    }

    private func completeSkimmingTransition(containerWidth: CGFloat) {
        guard !isAnimatingTransition else { return }
        isAnimatingTransition = true
        DebugLogger.info("SummarySkimmingContainer: 完成交互式切换到Skimming Mode")

        withAnimation(.spring(response: 0.28, dampingFraction: 0.92, blendDuration: 0)) {
            dragOffset = -containerWidth
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            isSkimmingPresented = true
            dragOffset = 0
            isAnimatingTransition = false
        }
    }

    private func cancelSkimmingTransition() {
        guard !isAnimatingTransition else { return }
        isAnimatingTransition = true

        withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
            dragOffset = 0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
            isSkimmingVisible = false
            isAnimatingTransition = false
        }
    }

    private func closeSkimmingMode() {
        guard isSkimmingPresented, !isAnimatingTransition else { return }
        isAnimatingTransition = true

        withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) {
            isSkimmingPresented = false
            dragOffset = 0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
            isSkimmingVisible = false
            isAnimatingTransition = false
        }
    }
}

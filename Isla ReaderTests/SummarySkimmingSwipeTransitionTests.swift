import CoreGraphics
import Testing
@testable import LanRead

struct SummarySkimmingSwipeTransitionTests {
    @Test
    func leftHorizontalDragMovesByTheFingerTranslation() {
        let translation = CGSize(width: -137, height: 18)

        #expect(SummarySkimmingSwipeTransition.isHorizontalLeftDrag(translation))
        #expect(
            SummarySkimmingSwipeTransition.offset(
                for: translation,
                containerWidth: 390
            ) == -137
        )
    }

    @Test
    func verticalAndRightDragsDoNotStartTheTransition() {
        #expect(
            !SummarySkimmingSwipeTransition.isHorizontalLeftDrag(
                CGSize(width: -20, height: 90)
            )
        )
        #expect(
            !SummarySkimmingSwipeTransition.isHorizontalLeftDrag(
                CGSize(width: 90, height: 10)
            )
        )
    }

    @Test
    func sufficientDistanceCompletesTheTransition() {
        #expect(
            SummarySkimmingSwipeTransition.shouldComplete(
                translation: CGSize(width: -50, height: 8),
                predictedEndTranslation: CGSize(width: -70, height: 8),
                containerWidth: 390
            )
        )
    }

    @Test
    func quickFlickCompletesBeforeTheDistanceThreshold() {
        #expect(
            SummarySkimmingSwipeTransition.shouldComplete(
                translation: CGSize(width: -30, height: 4),
                predictedEndTranslation: CGSize(width: -210, height: 4),
                containerWidth: 390
            )
        )
    }

    @Test
    func shortSlowDragReturnsToSummary() {
        #expect(
            !SummarySkimmingSwipeTransition.shouldComplete(
                translation: CGSize(width: -30, height: 4),
                predictedEndTranslation: CGSize(width: -60, height: 4),
                containerWidth: 390
            )
        )
    }
}

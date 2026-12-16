#if os(iOS)
import UIKit

@MainActor
final class SummarySkimmingPanGestureController: NSObject, UIGestureRecognizerDelegate {
    static let shared = SummarySkimmingPanGestureController()

    private weak var attachedView: UIView?
    private var isEnabled = false
    private var deliveredContinuousChange = false
    private var onChanged: ((CGSize) -> Void)?
    private var onEnded: ((CGSize, CGSize) -> Void)?
    private var onCancelled: (() -> Void)?
    private lazy var panGesture: UIPanGestureRecognizer = {
        let gesture = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        gesture.delegate = self
        gesture.maximumNumberOfTouches = 1
        gesture.cancelsTouchesInView = false
        return gesture
    }()

    func install(
        isEnabled: Bool,
        onChanged: @escaping (CGSize) -> Void,
        onEnded: @escaping (CGSize, CGSize) -> Void,
        onCancelled: @escaping () -> Void
    ) {
        self.isEnabled = isEnabled
        self.onChanged = onChanged
        self.onEnded = onEnded
        self.onCancelled = onCancelled

        if let presentationView = activePresentationView(), attachedView !== presentationView {
            attachedView?.removeGestureRecognizer(panGesture)
            attachedView = presentationView
            presentationView.addGestureRecognizer(panGesture)
        }
        if let attachedView {
            descendantScrollViews(in: attachedView).forEach {
                $0.panGestureRecognizer.require(toFail: panGesture)
            }
        }
        panGesture.isEnabled = isEnabled
    }

    func uninstall() {
        isEnabled = false
        panGesture.isEnabled = false
        attachedView?.removeGestureRecognizer(panGesture)
        attachedView = nil
        onChanged = nil
        onEnded = nil
        onCancelled = nil
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard isEnabled,
              let pan = gestureRecognizer as? UIPanGestureRecognizer else {
            return false
        }
        let velocity = pan.velocity(in: attachedView)
        return velocity.x < 0 && abs(velocity.x) > abs(velocity.y)
    }

    @objc
    private func handlePan(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: attachedView)
        let translationSize = CGSize(width: translation.x, height: translation.y)

        switch gesture.state {
        case .began:
            deliveredContinuousChange = false
        case .changed:
            deliveredContinuousChange = true
            onChanged?(translationSize)
        case .ended:
            let velocity = gesture.velocity(in: attachedView)
            let finalTranslation: CGSize

            if !deliveredContinuousChange,
               velocity.x < 0,
               abs(velocity.x) > abs(velocity.y) {
                let flickDistance = min(
                    120,
                    max(
                        SummarySkimmingSwipeTransition.minimumHorizontalDistance + 1,
                        abs(velocity.x) * 0.015
                    )
                )
                finalTranslation = CGSize(width: -flickDistance, height: 0)
                onChanged?(finalTranslation)
            } else {
                finalTranslation = translationSize
            }

            let projectionDuration: CGFloat = 0.18
            let projectedTranslation = CGSize(
                width: finalTranslation.width + velocity.x * projectionDuration,
                height: finalTranslation.height + velocity.y * projectionDuration
            )
            onEnded?(finalTranslation, projectedTranslation)
            deliveredContinuousChange = false
        case .cancelled, .failed:
            deliveredContinuousChange = false
            onCancelled?()
        default:
            break
        }
    }

    private func activePresentationView() -> UIView? {
        let windows = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
        guard let rootViewController =
                (windows.first(where: \.isKeyWindow) ?? windows.first)?.rootViewController else {
            return nil
        }

        var topViewController = rootViewController
        while let presentedViewController = topViewController.presentedViewController {
            topViewController = presentedViewController
        }
        return topViewController.view
    }

    private func descendantScrollViews(in view: UIView) -> [UIScrollView] {
        view.subviews.flatMap { subview in
            let nested = descendantScrollViews(in: subview)
            if let scrollView = subview as? UIScrollView {
                return [scrollView] + nested
            }
            return nested
        }
    }
}
#endif

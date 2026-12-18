import SwiftUI
import WebKit

/// Move the actual WebKit columns during a drag. Keep pagination and reading
/// progress on the original page until the motion has finished.
@MainActor
final class SinglePageTurn: ObservableObject {
    private weak var current: WKWebView?
    private weak var previous: WKWebView?
    private weak var next: WKWebView?

    private var animator: UIViewPropertyAnimator?
    private var origin: CGFloat = 0
    private var lastPageX: CGFloat = 0
    private var offset: CGFloat = 0
    private var lastDragTime: CFTimeInterval = 0
    private var dragVelocity: CGFloat = 0
    private(set) var isDragging = false
    var isAnimating: Bool { animator != nil }

    func attach(_ webView: WKWebView, active: Bool, opensAtEnd: Bool) {
        // A retained renderer may change roles when crossing a chapter boundary.
        if previous === webView { previous = nil }
        if next === webView { next = nil }
        if active {
            current = webView
        } else if opensAtEnd {
            previous = webView
        } else {
            next = webView
        }
        guard !isDragging, !isAnimating else { return }
        webView.transform = .identity
        webView.isHidden = !active
    }

    func drag(_ distance: CGFloat, page: Int, total: Int) {
        guard !isAnimating, let current, current.bounds.width > 0 else { return }
        let width = current.bounds.width
        let now = CACurrentMediaTime()
        let elapsed = now - lastDragTime
        if !isDragging {
            origin = CGFloat(page) * width
            lastPageX = CGFloat(max(0, total - 1)) * width
            isDragging = true
            dragVelocity = 0
        } else if elapsed > 0 {
            // Smooth the final few touch samples. The lift event alone can
            // report zero velocity even when the page is still moving quickly.
            let weight = min(1, elapsed / 0.05)
            dragVelocity += weight * ((distance - offset) / elapsed - dragVelocity)
        }
        lastDragTime = now
        offset = min(width, max(-width, distance))
        position(at: offset)
    }

    private func position(at distance: CGFloat) {
        guard let current else { return }
        let width = current.bounds.width
        let x = min(lastPageX, max(0, origin - distance))
        current.scrollView.contentOffset = CGPoint(x: x, y: 0)

        // At a chapter break the adjacent document continues the same track.
        let overflow = distance - (origin - x)
        current.transform = CGAffineTransform(translationX: overflow, y: 0)
        if origin == 0 {
            previous?.transform = CGAffineTransform(translationX: min(0, overflow - width), y: 0)
            previous?.isHidden = false
        }
        if origin == lastPageX {
            next?.transform = CGAffineTransform(translationX: max(0, overflow + width), y: 0)
            next?.isHidden = false
        }
    }

    func settle(direction: CGFloat, velocity: CGFloat, completion: @escaping () -> Void = {}) {
        guard isDragging else { return }
        isDragging = false
        guard let current, current.bounds.width > 0 else { return }
        let width = current.bounds.width
        let target = direction * width
        let remaining = abs(target - offset)
        guard remaining > 0.5 else {
            position(at: target)
            completion()
            return
        }

        // UIKit can present the first sample several frames into the curve.
        // Ease into it to avoid a visible jump when the finger lifts.
        let sign: CGFloat = target > offset ? 1 : -1
        let stillMoving = direction != 0 && CACurrentMediaTime() - lastDragTime < 0.07
        let speed = max(0, velocity * sign, stillMoving ? dragVelocity * sign : 0)
        let duration = max(0.12, (0.13 + 0.18 * remaining / width) / (1 + speed / 4200))
        let initialSlope = min(1.8, 0.4 * speed * duration / remaining)
        let animation = UIViewPropertyAnimator(
            duration: duration,
            controlPoint1: CGPoint(x: 0.40, y: 0.40 * initialSlope),
            controlPoint2: CGPoint(x: 0.58, y: 1)
        ) { [weak self] in
            self?.position(at: target)
        }
        animator = animation
        animation.addCompletion { [weak self] _ in
            self?.animator = nil
            completion()
        }
        animation.startAnimation()
    }

    func cancel() {
        guard isDragging || isAnimating else { return }
        animator?.stopAnimation(true)
        animator = nil
        isDragging = false
        position(at: 0)
        previous?.isHidden = true
        next?.isHidden = true
    }
}

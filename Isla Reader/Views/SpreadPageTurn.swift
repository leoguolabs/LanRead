import SwiftUI
import UIKit

/// Keeps the outgoing pages above both chapter renderers until WebKit positions the new spread.
final class SpreadPageTurn: ObservableObject {
    weak var source: UIView?
    fileprivate weak var overlay: UIView?
    private var destination: (chapter: String, page: Int?)?
    private var outgoingPages: [UIView] = []
    private var forward = true

    func cover(chapter: String, page: Int?, forward: Bool) {
        cancel()
        guard !UIAccessibility.isReduceMotionEnabled,
              let source, let overlay, source.window === overlay.window,
              !source.bounds.isEmpty, source.bounds.size == overlay.bounds.size else { return }

        let half = source.bounds.width / 2
        for x in [CGFloat.zero, half] {
            let rect = CGRect(x: x, y: 0, width: half, height: source.bounds.height)
            guard let page = source.resizableSnapshotView(from: rect, afterScreenUpdates: false, withCapInsets: .zero) else {
                cancel()
                return
            }
            page.frame = rect
            overlay.addSubview(page)
            outgoingPages.append(page)
        }
        self.forward = forward
        destination = (chapter, page)
        // Interrupted navigation or a terminated web process must never leave a stale page on top.
        let firstPage = outgoingPages[0]
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self, weak firstPage] in
            guard let self, let firstPage, self.outgoingPages.first === firstPage else { return }
            self.cancel()
        }
    }

    func reveal(chapter: String, page: Int) {
        guard let destination, destination.chapter == chapter,
              destination.page == nil || destination.page == page else { return }
        self.destination = nil
        // Start at the outside edge being turned. The facing page follows across the binding.
        for (index, snapshot) in outgoingPages.enumerated() {
            let leads = index == (forward ? 1 : 0)
            UIView.animate(withDuration: 0.20, delay: leads ? 0 : 0.085,
                           options: [.curveEaseInOut, .allowUserInteraction]) {
                snapshot.alpha = 0
            } completion: { _ in
                snapshot.removeFromSuperview()
            }
        }
        outgoingPages.removeAll()
    }

    func cancel() {
        destination = nil
        outgoingPages.removeAll()
        overlay?.subviews.forEach { $0.removeFromSuperview() }
    }
}

struct SpreadPageTurnOverlay: UIViewRepresentable {
    let turn: SpreadPageTurn

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        view.accessibilityElementsHidden = true
        view.clipsToBounds = true
        turn.overlay = view
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {}
}

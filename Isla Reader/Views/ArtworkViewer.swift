import SwiftUI
import UIKit

struct ArtworkViewer: View {
    let gallery: JournalGallery
    let work: JournalGallery.Artwork
    @Binding var isSaved: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            controls
            GeometryReader { proxy in
                let wide = proxy.size.width > proxy.size.height * 1.25
                let layout = wide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
                layout {
                    ArtworkZoomView(asset: work.asset)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Text(verbatim: work.displayTitle))
                        .accessibilityAddTraits(.isImage)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    ScrollView {
                        credits
                            .frame(maxWidth: 640, alignment: .leading)
                            .padding(20)
                            .frame(maxWidth: .infinity)
                    }
                    .frame(width: wide ? min(380, proxy.size.width * 0.42) : nil,
                           height: wide ? nil : min(300, proxy.size.height * 0.4))
                }
            }
        }
        .lanReadPage()
    }

    private var controls: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.body.weight(.medium)).frame(width: 44, height: 44)
            }
            .accessibilityLabel(Text("common.close"))
            .accessibilityIdentifier("journal.gallery.close")
            Spacer(minLength: 0)
            Link(destination: work.originalURL) {
                ViewThatFits(in: .horizontal) {
                    Label("journal.gallery.original", systemImage: "arrow.up.right.square")
                        .font(.subheadline.weight(.medium))
                    Image(systemName: "arrow.up.right.square")
                }
                .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel(Text("journal.gallery.original"))
            .accessibilityIdentifier("journal.gallery.original")
            ArtworkBookmark(title: work.displayTitle, isSaved: $isSaved)
                .accessibilityIdentifier("journal.gallery.viewer.save")
        }
        .padding(.horizontal, 10)
    }

    private var credits: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: work.displayTitle)
                .font(.system(.title2, design: .serif, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: work.byline)
                .font(.subheadline).foregroundStyle(LanReadColors.secondary)
            Text(verbatim: work.caption).font(.body).padding(.top, 4)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 20) { sourceLinks }
                VStack(alignment: .leading, spacing: 0) { sourceLinks }
            }
            .font(.footnote.weight(.medium))
        }
    }

    @ViewBuilder private var sourceLinks: some View {
        Link(destination: work.sourceURL) {
            Label("journal.gallery.source", systemImage: "arrow.up.right")
                .frame(minHeight: 44)
        }
        .accessibilityIdentifier("journal.gallery.source")
        Link(destination: gallery.licenseURL) {
            Text(verbatim: gallery.license).frame(minHeight: 44)
        }
    }
}

/// Native pinch and pan on iOS 16. Only a change of viewport, such as rotating
/// the phone, should reset zoom. Saving an artwork keeps the current crop.
private struct ArtworkZoomView: UIViewRepresentable {
    let asset: String

    func makeUIView(context: Context) -> Canvas {
        Canvas(image: UIImage(named: asset))
    }

    func updateUIView(_ uiView: Canvas, context: Context) {}

    final class Canvas: UIScrollView, UIScrollViewDelegate {
        private let photo: UIImageView
        private var viewport: CGSize = .zero

        init(image: UIImage?) {
            photo = UIImageView(image: image)
            super.init(frame: .zero)
            delegate = self
            maximumZoomScale = 4
            showsVerticalScrollIndicator = false
            showsHorizontalScrollIndicator = false
            contentInsetAdjustmentBehavior = .never
            addSubview(photo)
            let doubleTap = UITapGestureRecognizer(target: self, action: #selector(toggleZoom))
            doubleTap.numberOfTapsRequired = 2
            addGestureRecognizer(doubleTap)
        }

        required init?(coder: NSCoder) { nil }

        override func layoutSubviews() {
            super.layoutSubviews()
            if bounds.size != viewport, !bounds.isEmpty, let image = photo.image {
                viewport = bounds.size
                zoomScale = 1
                let scale = min(bounds.width / image.size.width, bounds.height / image.size.height)
                let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
                photo.frame = CGRect(origin: .zero, size: size)
                contentSize = size
            }
            photo.center = CGPoint(x: max(bounds.width, contentSize.width) / 2,
                                   y: max(bounds.height, contentSize.height) / 2)
        }

        func viewForZooming(in scrollView: UIScrollView) -> UIView? { photo }

        @objc private func toggleZoom(_ gesture: UITapGestureRecognizer) {
            guard zoomScale == 1 else {
                setZoomScale(1, animated: true)
                return
            }
            let point = gesture.location(in: photo)
            let size = CGSize(width: bounds.width / 2.5, height: bounds.height / 2.5)
            let origin = CGPoint(x: point.x - size.width / 2, y: point.y - size.height / 2)
            zoom(to: CGRect(origin: origin, size: size), animated: true)
        }
    }
}

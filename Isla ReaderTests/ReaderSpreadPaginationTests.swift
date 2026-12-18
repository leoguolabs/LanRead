import SwiftUI
import WebKit
import XCTest
@testable import LanRead

@MainActor
final class ReaderSpreadPaginationTests: XCTestCase {
    func testPortraitGuideCountsOnlyColumnsWithContent() async throws {
        let ready = expectation(description: "Paginated the guide")
        ready.assertForOverFulfill = false
        let reader = ReaderWebView(
            contentID: "portrait-guide", htmlContent: "<h1>One</h1><p>Short chapter</p>",
            appSettings: .shared, isDarkMode: false, layout: .single, currentPageIndex: .constant(0),
            totalPages: Binding(get: { 1 }, set: { _ in ready.fulfill() }),
            selectionAction: .constant(nil), highlights: []
        )
        let (window, web) = try host(reader, width: 820, height: 1080)
        defer { window.isHidden = true }
        await fulfillment(of: [ready], timeout: 10)
        let pages = try await web.evaluateJavaScript("""
            (() => {
                const root = getReaderBookRoot();
                const counts = [measuredPages];
                root.insertAdjacentHTML('beforeend', '<p style="break-before:column">Last line</p>');
                applyPagination(1, 0, null);
                counts.push(measuredPages);
                return counts;
            })()
            """)
        XCTAssertEqual(pages as? [Int], [1, 2])
    }

    func testFivePagesEndWithAnEmptyFacingPage() async throws {
        let paginated = expectation(description: "Measured five printed pages")
        paginated.assertForOverFulfill = false
        var pageCount = 1
        let chapter = (1...5).map { page in
            let breakStyle = page == 1 ? "" : "break-before:column"
            return "<p style='\(breakStyle)'><span id='leaf-\(page)'>Paper page \(page)</span></p>"
        }.joined()
        let reader = ReaderWebView(
            contentID: "five-page-spread", htmlContent: chapter, appSettings: .shared,
            isDarkMode: false, layout: .spread, currentPageIndex: .constant(0),
            totalPages: Binding(get: { pageCount }, set: {
                pageCount = $0
                if $0 == 5 { paginated.fulfill() }
            }), selectionAction: .constant(nil), highlights: []
        )
        let (window, web) = try host(reader)
        defer { window.isHidden = true }
        await fulfillment(of: [paginated], timeout: 10)
        for start in [1, 3, 5] {
            let visible = try await web.evaluateJavaScript("""
                (() => {
                    scrollToPage(\(start - 1), false);
                    return Array.from(document.querySelectorAll('[id^="leaf-"]')).flatMap(element => {
                        const rect = element.getBoundingClientRect();
                        if (rect.left < 0 || rect.right > window.innerWidth) { return []; }
                        return [element.id + (rect.left < window.innerWidth / 2 ? '-left' : '-right')];
                    });
                })()
                """)
            let expected = start == 5 ? ["leaf-5-left"] : ["leaf-\(start)-left", "leaf-\(start + 1)-right"]
            XCTAssertEqual(visible as? [String], expected)
        }
    }

    func testLongChapterPaginationPreservesTextAndMeasuresLayout() async throws {
        let ready = expectation(description: "WebKit has paginated the reader")
        ready.assertForOverFulfill = false
        let reader = ReaderWebView(
            contentID: "long-chapter-benchmark", htmlContent: "<p>Opening</p>", appSettings: .shared,
            isDarkMode: false, layout: .spread, currentPageIndex: .constant(0),
            totalPages: Binding(get: { 1 }, set: { _ in ready.fulfill() }),
            selectionAction: .constant(nil), highlights: []
        )
        let (window, web) = try host(reader)
        defer { window.isHidden = true }
        await fulfillment(of: [ready], timeout: 10)
        let metrics = try await web.evaluateJavaScript("""
            (() => {
                const root = getReaderBookRoot();
                const sentence = 'Reading a long chapter with an <em>emphasized passage</em> and a few more words. ';
                root.innerHTML = Array.from({length: 240}, (_, i) =>
                    '<p>Paragraph ' + i + '. ' + sentence.repeat(3) + '</p>').join('');
                const text = root.textContent;
                const durations = [];
                for (let i = 0; i < 3; i++) {
                    const start = performance.now();
                    applyPagination(2, 0, null);
                    durations.push(performance.now() - start);
                    if (root.textContent !== text) { return null; }
                }
                return { pages: measuredPages, milliseconds: durations };
            })()
            """)
        let measurement = try XCTUnwrap(metrics as? [String: Any])
        XCTAssertGreaterThan(try XCTUnwrap(measurement["pages"] as? Int), 20)
        let attachment = XCTAttachment(string: String(describing: measurement))
        attachment.name = "Long chapter WebKit pagination"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func host(_ reader: ReaderWebView, width: CGFloat = 1000, height: CGFloat = 650) throws -> (UIWindow, WKWebView) {
        let host = UIHostingController(rootView: reader.frame(width: width, height: height))
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = host
        window.isHidden = false
        host.view.layoutIfNeeded()

        func findWebView(_ view: UIView) -> WKWebView? {
            if let web = view as? WKWebView { return web }
            return view.subviews.lazy.compactMap(findWebView).first
        }
        return (window, try XCTUnwrap(findWebView(host.view)))
    }
}

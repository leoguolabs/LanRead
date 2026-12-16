import SwiftUI
import WebKit
import XCTest
@testable import LanRead

@MainActor
final class ReaderHighlightNavigationTests: XCTestCase {
    func testNavigatingToHighlightMovesTheDocumentAsWellAsThePageNumber() async throws {
        let changedPage = expectation(description: "Page binding moved to the saved highlight")
        var page = 0
        let parent = ReaderWebView(
            contentID: "highlight-navigation-test",
            htmlContent: "",
            appSettings: .shared,
            isDarkMode: false,
            currentPageIndex: Binding(get: { page }, set: {
                page = $0
                if page == 3 { changedPage.fulfill() }
            }),
            totalPages: .constant(4),
            selectionAction: .constant(nil),
            highlights: [],
            highlightTextOffset: 30,
            highlightNavigationToken: 1
        )
        let coordinator = parent.makeCoordinator()
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 375, height: 690))
        webView.scrollView.isScrollEnabled = false
        webView.navigationDelegate = coordinator
        coordinator.webView = webView

        // Four fixed pages isolate navigation from changes in font metrics or EPUB layout.
        webView.loadHTMLString("""
            <meta name="viewport" content="width=device-width, initial-scale=1">
            <style>
            #pages { width:300px; overflow:hidden }
            article { width:1200px; height:100px; position:relative }
            mark { position:absolute; left:920px }
            </style>
            <div id="pages"><article><mark>saved passage</mark></article></div>
            <script>
            const pages = document.querySelector('#pages');
            function applyPagination() {}
            function applyNativeHighlights() {}
            function scrollToPage(page) { pages.scrollLeft = page * pages.clientWidth; }
            function getPageForTextOffset() {
                return Math.floor(document.querySelector('mark').offsetLeft / pages.clientWidth);
            }
            </script>
            """, baseURL: nil)

        await fulfillment(of: [changedPage], timeout: 8)
        let isInView = try await webView.evaluateJavaScript("""
            (() => {
                const rect = document.querySelector('mark').getBoundingClientRect();
                const viewport = pages.getBoundingClientRect();
                return pages.scrollLeft === 3 * pages.clientWidth &&
                    rect.left >= viewport.left && rect.right <= viewport.right;
            })()
            """)
        XCTAssertEqual(page, 3)
        XCTAssertEqual(isInView as? Bool, true, "The saved passage should be visible on the page displayed to the reader")
    }
}

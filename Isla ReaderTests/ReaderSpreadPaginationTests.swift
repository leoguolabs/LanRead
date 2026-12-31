import SwiftUI
import WebKit
import XCTest
@testable import LanRead

@MainActor
final class ReaderSpreadPaginationTests: XCTestCase {
    func testHighlightsAndLinksClaimTapsBeforeWebKitClicksButPlainTextDoesNot() async throws {
        let ready = expectation(description: "The reader has loaded")
        ready.assertForOverFulfill = false
        let touches = expectation(description: "Three independent touches")
        touches.expectedFulfillmentCount = 3
        var actions: [Bool] = []
        let reader = ReaderWebView(
            contentID: "touch-targets", htmlContent: "<p>Text</p>",
            appSettings: .shared, isDarkMode: false,
            currentPageIndex: .constant(0),
            totalPages: Binding(get: { 1 }, set: { _ in ready.fulfill() }),
            selectionAction: .constant(nil), highlights: [],
            onContentTouchStart: { targetsAction in
                actions.append(targetsAction)
                touches.fulfill()
            }
        )
        let (window, web) = try host(reader, width: 375, height: 680)
        defer { window.isHidden = true }
        await fulfillment(of: [ready], timeout: 10)

        // Edge navigation runs on touchend, before WebKit dispatches a click.
        _ = try await web.evaluateJavaScript("""
            (() => {
                const root = getReaderBookRoot();
                root.innerHTML = '<mark class="reader-highlight" data-highlight-id="1"><b>註記</b></mark>' +
                    '<a href="#chapter"><i>章節</i></a><p>正文</p>';
                for (const node of root.querySelectorAll('b, i, p')) {
                    node.dispatchEvent(new Event('touchstart', { bubbles: true }));
                    node.dispatchEvent(new Event('touchend', { bubbles: true }));
                }
            })()
            """)
        await fulfillment(of: [touches], timeout: 5)
        XCTAssertEqual(actions, [true, true, false])
    }

    func testSinglePageDragTracksPastHalfwayAndCanReturnWithoutCommitting() async throws {
        let ready = expectation(description: "Both columns are ready")
        ready.assertForOverFulfill = false
        let turn = SinglePageTurn()
        let reader = ReaderWebView(
            contentID: "single-page-drag",
            htmlContent: "<p>First</p><p style='break-before:column'>Second</p>",
            appSettings: .shared, isDarkMode: false, layout: .single,
            currentPageIndex: .constant(0),
            totalPages: Binding(get: { 2 }, set: { if $0 == 2 { ready.fulfill() } }),
            selectionAction: .constant(nil), highlights: [], singleTurn: turn
        )
        let (window, web) = try host(reader, width: 375, height: 680)
        defer { window.isHidden = true }
        await fulfillment(of: [ready], timeout: 10)

        let width = web.bounds.width
        for fraction in [0.35, 0.50, 0.72, 0.30] {
            turn.drag(-width * fraction, page: 0, total: 2)
            XCTAssertEqual(web.scrollView.contentOffset.x, width * fraction, accuracy: 1)
        }
        let returned = expectation(description: "Cancelled turn returned to page one")
        turn.settle(direction: 0, velocity: 420) { returned.fulfill() }
        await fulfillment(of: [returned], timeout: 2)
        XCTAssertEqual(web.scrollView.contentOffset.x, 0, accuracy: 1)

        turn.drag(-width * 0.55, page: 0, total: 2)
        let arrived = expectation(description: "Turn continued to page two")
        turn.settle(direction: -1, velocity: -500) { arrived.fulfill() }
        await fulfillment(of: [arrived], timeout: 2)
        XCTAssertEqual(web.scrollView.contentOffset.x, width, accuracy: 1)
        XCTAssertFalse(turn.isAnimating)
    }

    func testSelectionKeepsBlocksAndLineBreaksWithoutMovingAnchors() async throws {
        let ready = expectation(description: "Loaded selection fixture")
        ready.assertForOverFulfill = false
        let reader = ReaderWebView(
            contentID: "selection-blocks",
            htmlContent: """
            <p>First <em>line</em>.<sup><a role="doc-noteref" href="#fn1">1</a></sup></p>
            <p>12 <a href="notes.xhtml">readers</a></p><h2>关键词</h2><p><strong>ocean</strong> · fish<br>海洋</p>
            """,
            appSettings: .shared, isDarkMode: false, currentPageIndex: .constant(0),
            totalPages: Binding(get: { 1 }, set: { _ in ready.fulfill() }),
            selectionAction: .constant(nil), highlights: []
        )
        let (window, web) = try host(reader)
        defer { window.isHidden = true }
        await fulfillment(of: [ready], timeout: 10)
        let result = try await web.evaluateJavaScript("""
            (() => {
                const root = getReaderBookRoot();
                const range = document.createRange();
                const first = root.querySelector('p');
                const continuation = document.createElement('p');
                continuation.className = 'reader-generated-continuation';
                while (first.childNodes.length > 1) { continuation.appendChild(first.childNodes[1]); }
                first.after(continuation);
                range.setStart(first.firstChild, 2);
                range.setEnd(root.querySelector('br').nextSibling, 1);
                const selection = window.getSelection();
                selection.removeAllRanges();
                selection.addRange(range);
                const payload = serializeSelection();
                return [payload.cleanedText,
                        extractCleanedTextFromOffsets(payload.start, payload.end, buildTextSegments()),
                        document.body.textContent.slice(payload.start, payload.end), range.toString()];
            })()
            """)
        let values = try XCTUnwrap(result as? [String])
        let expected = "rst line.\n\n12 readers\n\n关键词\n\nocean · fish\n海"
        XCTAssertEqual(SelectionTextSanitizer.sanitizedForHighlightAndAI(values[0]), expected)
        XCTAssertEqual(values[1], expected)
        XCTAssertEqual(values[2], values[3])
    }

    func testReadAloudUsesCurrentPageAndPreservesSelectionOffsetsAroundHiddenNotes() async throws {
        let ready = expectation(description: "Paginated the speech fixture")
        ready.assertForOverFulfill = false
        let reader = ReaderWebView(
            contentID: "speech-offsets",
            htmlContent: """
            <p>Page one<span hidden>Hidden</span><br>Still page one.</p>
            <p style="display:none">Invisible</p>
            <p style="break-before:column">📚 在<em>这里</em>读书。<sup><a role="doc-noteref" href="#fn1">1</a></sup>下一句。</p>
            """,
            appSettings: .shared, isDarkMode: false, layout: .single, currentPageIndex: .constant(0),
            totalPages: Binding(get: { 1 }, set: { _ in ready.fulfill() }),
            selectionAction: .constant(nil), highlights: []
        )
        let (window, web) = try host(reader, width: 375, height: 680)
        defer { window.isHidden = true }
        await fulfillment(of: [ready], timeout: 10)
        let result = try await web.evaluateJavaScript("""
            (() => {
                const before = document.body.textContent;
                scrollToPage(1, false, 'test');
                const blocks = readAloudBlocks(null, null);
                const start = before.indexOf('这里');
                const selection = readAloudBlocks(start, start + 4);
                const page = markReadAloud(start, start + 4);
                markReadAloud(null, null);
                return [blocks.map(b => b.text).join('').trim(), selection[0].text,
                        String(page), String(before === document.body.textContent)];
            })()
            """)
        XCTAssertEqual(result as? [String], ["📚 在这里读书。 下一句。", "这里读书", "1", "true"])
    }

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

    func testRecallUsesOnlyVisibleWordsAndFindsAMatchAcrossInlineMarkup() async throws {
        let ready = expectation(description: "Paginated the search fixture")
        ready.assertForOverFulfill = false
        let reader = ReaderWebView(
            contentID: "reading-passage-offsets",
            htmlContent: """
            <p>First page<span hidden>Café lighthouse</span></p>
            <p style="display:none">Hidden words</p>
            <p style="break-before:column">📚 Café <em>light</em>house<a role="doc-noteref" href="#fn">note</a></p>
            """,
            appSettings: .shared, isDarkMode: false, layout: .single, currentPageIndex: .constant(0),
            totalPages: Binding(get: { 1 }, set: { _ in ready.fulfill() }),
            selectionAction: .constant(nil), highlights: []
        )
        let (window, web) = try host(reader, width: 375, height: 680)
        defer { window.isHidden = true }
        await fulfillment(of: [ready], timeout: 10)
        let before = try await web.evaluateJavaScript("document.body.textContent") as? String
        let first = try await web.evaluateJavaScript(ReadingPassageScript.visiblePage) as? [String: Any]
        XCTAssertEqual((first?["text"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), "First page")
        let page: Any? = try await withCheckedThrowingContinuation { continuation in
            web.callAsyncJavaScript(ReadingPassageScript.search, arguments: ["term": "CAFE LIGHTHOUSE"], in: nil, in: .page) {
                continuation.resume(with: $0)
            }
        }
        XCTAssertEqual(page as? Int, 1)
        _ = try await web.evaluateJavaScript("scrollToPage(1, false, 'test')")
        let second = try await web.evaluateJavaScript(ReadingPassageScript.visiblePage) as? [String: Any]
        XCTAssertEqual((second?["text"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), "📚 Café lighthouse")
        let after = try await web.evaluateJavaScript("document.body.textContent") as? String
        XCTAssertEqual(before, after)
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

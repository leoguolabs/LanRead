import UIKit
import XCTest

@MainActor
final class RecommendationLayoutUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
        let tablet = UIDevice.current.userInterfaceIdiom == .pad
        XCUIDevice.shared.orientation = tablet ? .landscapeLeft : .portrait
        app.launchArguments += ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
                                "-app_language", "zh-Hans", "-app_theme", tablet ? "light" : "dark"]
        openBooklists()
    }

    private func openBooklists() {
        app.launch()
        let consent = app.buttons["ai.consent.decline"]
        if consent.waitForExistence(timeout: 4) { consent.tap() }
        let tab = app.tabBars.buttons["推荐"]
        let discover = tab.exists ? tab : app.buttons["推荐"].firstMatch
        XCTAssertTrue(discover.waitForExistence(timeout: 10))
        discover.tap()
        XCTAssertTrue(app.buttons["recommendations.layout.shelf"].waitForExistence(timeout: 10))
    }

    private func screenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func goBackFromDetails(file: StaticString = #filePath, line: UInt = #line) {
        // The first navigation button on iPad may toggle the sidebar.
        let back = app.navigationBars.buttons["BackButton"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 5), file: file, line: line)
        back.tap()
    }

    func testQuarterlyAndAnnualRankingsOpenDetailsAndBookMap() throws {
        XCTAssertTrue(app.buttons["recommendations.filter.quarterly"].isSelected)
        app.buttons["recommendations.layout.list"].tap()
        for period in ["quarterly", "annual"] {
            let tab = app.buttons["recommendations.filter." + period]
            tab.tap()
            XCTAssertTrue(tab.isSelected)
            XCTAssertTrue(app.staticTexts["recommendations.updated"].waitForExistence(timeout: 30))
            XCTAssertEqual(app.staticTexts["recommendations.total"].label, "120 本")
            let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "recommendation."))
            let window = period == "quarterly" ? "近 90 天" : "近一年"
            var expectedCounts = [Int]()
            var entries = [String]()
            for index in 0..<3 {
                let row = rows.element(boundBy: index)
                let label = row.label
                let value = try XCTUnwrap(label.components(separatedBy: window + "有 ").dropFirst().first)
                let count = try XCTUnwrap(Int(value.prefix(while: \.isNumber)))
                XCTAssertGreaterThan(count, 0)
                expectedCounts.append(count)
                entries.append("\(row.identifier) \(label)")
            }
            XCTAssertEqual(expectedCounts, expectedCounts.sorted(by: >))
            let report = XCTAttachment(string: entries.joined(separator: "\n"))
            report.name = period + "-leaders"
            report.lifetime = .keepAlways
            add(report)
            screenshot("Discover-" + period)
            let leader = rows.element(boundBy: 0)
            let workID = String(leader.identifier.dropFirst("recommendation.".count))
            leader.tap()
            let count = app.staticTexts["recommendations.detail.period"]
            XCTAssertTrue(count.waitForExistence(timeout: 10))
            XCTAssertEqual(count.label, "\(window)有 \(expectedCounts[0]) 人推荐")
            if period == "annual" {
                app.buttons["recommendations.detail.map"].tap()
                let focused = app.buttons["bookMap.detail." + workID]
                XCTAssertTrue(focused.waitForExistence(timeout: 45))
                screenshot("Map-from-ranking")
                app.navigationBars.buttons.element(boundBy: 0).tap()
                XCTAssertTrue(count.waitForExistence(timeout: 8))
            }
            app.navigationBars.buttons.element(boundBy: 0).tap()
            XCTAssertTrue(tab.waitForExistence(timeout: 8))
            XCTAssertTrue(tab.isSelected)
        }
        app.buttons["recommendations.layout.shelf"].tap()
    }

    func testFullscreenMapKeepsZoomAndSelectionAcrossDetailsAndRotation() throws {
        app.buttons["recommendations.map"].tap()
        let enter = app.buttons["bookMap.fullscreen"]
        let exit = app.buttons["bookMap.exitFullscreen"]
        let sky = app.descendants(matching: .any)["bookMap.sky"].firstMatch
        let search = app.textFields["bookMap.search"]
        XCTAssertTrue(enter.waitForExistence(timeout: 45))
        screenshot("Map-inline")
        let embeddedHeight = sky.frame.height
        app.buttons["bookMap.mapZoomIn"].tap()
        let zoom = try XCTUnwrap(sky.value as? String)
        enter.tap()
        XCTAssertTrue(exit.waitForExistence(timeout: 5))
        XCTAssertFalse(search.exists)
        XCTAssertFalse(app.tabBars.firstMatch.isHittable)
        XCTAssertEqual(sky.value as? String, zoom)
        XCTAssertEqual(sky.frame.width, app.frame.width, accuracy: 2)
        XCTAssertEqual(sky.frame.height, app.frame.height, accuracy: 2)
        app.buttons["bookMap.mapReset"].tap()
        screenshot("Map-fullscreen")
        let portraitSize = app.frame.size
        func rotate(_ orientation: UIDeviceOrientation, to size: CGSize) {
            XCUIDevice.shared.orientation = orientation
            let resized = NSPredicate { _, _ in
                let frame = sky.frame
                return abs(frame.width - size.width) < 2 && abs(frame.height - size.height) < 2
            }
            let settled = XCTNSPredicateExpectation(predicate: resized, object: sky)
            XCTAssertEqual(XCTWaiter.wait(for: [settled], timeout: 8), .completed)
        }
        rotate(.landscapeLeft, to: CGSize(width: portraitSize.height, height: portraitSize.width))
        screenshot("Map-landscape")
        rotate(.portrait, to: portraitSize)
        app.buttons["bookMap.mapZoomIn"].tap()
        sky.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: sky.coordinate(withNormalizedOffset: CGVector(dx: 0.65, dy: 0.65)))
        screenshot("Map-panned")
        exit.tap()
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        XCTAssertEqual(sky.value as? String, zoom)
        XCTAssertEqual(sky.frame.height, embeddedHeight, accuracy: 2)
        screenshot("Map-panned-inline")
        search.tap()
        search.typeText("SICP")
        let result = app.buttons["bookMap.focus.OL3267304W"]
        XCTAssertTrue(result.waitForExistence(timeout: 6))
        result.tap()
        let detail = app.buttons["bookMap.detail.OL3267304W"]
        XCTAssertTrue(detail.waitForExistence(timeout: 6))
        enter.tap()
        XCTAssertTrue(exit.waitForExistence(timeout: 5))
        XCTAssertFalse(detail.exists)
        screenshot("Map-fullscreen-focused")
        sky.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let title = app.staticTexts["recommendations.detail.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        XCTAssertEqual(title.label, "计算机程序的构造和解释")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(exit.waitForExistence(timeout: 5))
        exit.tap()
        XCTAssertTrue(detail.waitForExistence(timeout: 5))
        XCTAssertTrue(search.isHittable)
        XCTAssertTrue(app.tabBars.firstMatch.isHittable)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["recommendations.map"].waitForExistence(timeout: 6))
    }

    func testMapSearchConnectionsDetailsAndReturn() throws {
        app.buttons["recommendations.map"].tap()
        let stats = app.staticTexts["bookMap.stats"]
        XCTAssertTrue(stats.waitForExistence(timeout: 45))
        let full = stats.label
        XCTAssertTrue(full.contains("15,719") && full.contains("20,371"), full)
        screenshot("Map-overview")
        let sky = app.descendants(matching: .any)["bookMap.sky"].firstMatch
        let originalZoom = try XCTUnwrap(sky.value as? String)
        app.buttons["bookMap.mapZoomIn"].tap()
        XCTAssertNotEqual(sky.value as? String, originalZoom)
        app.buttons["bookMap.mapReset"].tap()
        XCTAssertEqual(sky.value as? String, originalZoom)
        app.buttons["bookMap.topics"].tap()
        app.buttons["编程与技术"].tap()
        XCTAssertNotEqual(stats.label, full)
        let search = app.textFields["bookMap.search"]
        search.tap()
        search.typeText("Wanda June")
        let distant = app.buttons["bookMap.focus.OL98467W"]
        XCTAssertTrue(distant.waitForExistence(timeout: 6))
        distant.tap()
        XCTAssertTrue(app.buttons["bookMap.detail.OL98467W"].waitForExistence(timeout: 6))
        XCTAssertNotEqual(sky.value as? String, originalZoom)
        search.tap()
        search.typeText("SICP")
        let result = app.buttons["bookMap.focus.OL3267304W"]
        XCTAssertTrue(result.waitForExistence(timeout: 6))
        result.tap()
        XCTAssertTrue(app.buttons["bookMap.detail.OL3267304W"].waitForExistence(timeout: 8))
        XCTAssertEqual(stats.label, full)
        XCTAssertNotEqual(sky.value as? String, originalZoom)
        screenshot("Map-SICP")
        XCTAssertTrue(sky.exists)
        sky.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let focusedTitle = app.staticTexts["recommendations.detail.title"]
        XCTAssertTrue(focusedTitle.waitForExistence(timeout: 8))
        XCTAssertEqual(focusedTitle.label, "计算机程序的构造和解释")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["bookMap.detail.OL3267304W"].waitForExistence(timeout: 8))
        let neighbor = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "bookMap.focus.")).firstMatch
        let id = String(neighbor.identifier.dropFirst("bookMap.focus.".count))
        neighbor.tap()
        let detail = app.buttons["bookMap.detail." + id]
        XCTAssertTrue(detail.waitForExistence(timeout: 8))
        let name = detail.label
        detail.tap()
        let title = app.staticTexts["recommendations.detail.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        XCTAssertTrue(name.contains(title.label))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(detail.waitForExistence(timeout: 8))
        app.buttons["bookMap.reset"].tap()
        XCTAssertEqual(stats.label, full)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["recommendations.filter.quarterly"].isSelected)
    }

    func testShelfAndListArrangeTheSameWorksAndRememberTheChoice() {
        let shelf = app.buttons["recommendations.layout.shelf"]
        let list = app.buttons["recommendations.layout.list"]
        shelf.tap()
        let entries = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "recommendation."))
        XCTAssertTrue(entries.element(boundBy: 1).waitForExistence(timeout: 8))
        let pair = (0..<2).map { app.buttons[entries.element(boundBy: $0).identifier] }
            .sorted { $0.frame.minX < $1.frame.minX }
        let first = pair[0]
        let second = pair[1]
        XCTAssertTrue(shelf.isSelected)
        XCTAssertLessThanOrEqual(first.frame.maxX, second.frame.minX)
        XCTAssertLessThan(max(first.frame.minY, second.frame.minY), min(first.frame.maxY, second.frame.maxY))
        screenshot("Discover-shelf")

        list.tap()
        XCTAssertTrue(list.isSelected)
        XCTAssertGreaterThanOrEqual(second.frame.minY + 1, first.frame.maxY)
        XCTAssertEqual(first.frame.minX, second.frame.minX, accuracy: 2)
        screenshot("Discover-list")

        app.terminate()
        openBooklists()
        XCTAssertTrue(list.isSelected)
        XCTAssertTrue(first.waitForExistence(timeout: 8))
        XCTAssertTrue(second.exists)
        shelf.tap()
    }

    func testChangingLayoutKeepsTheGuideFilterAndSearch() {
        app.buttons["recommendations.filter.ready"].tap()
        let search = app.descendants(matching: .any)["recommendations.search"]
        search.tap()
        search.typeText("DDIA\n")
        let result = app.buttons["recommendation.OL19293745W"]
        for mode in ["list", "shelf"] {
            app.buttons["recommendations.layout." + mode].tap()
            XCTAssertTrue(app.buttons["recommendations.filter.ready"].isSelected)
            XCTAssertEqual(search.value as? String, "DDIA")
            XCTAssertTrue(result.waitForExistence(timeout: 15))
            XCTAssertTrue(result.label.contains("设计数据密集型应用"))
            XCTAssertFalse(app.buttons["recommendation.OL88800W"].exists)
            result.tap()
            XCTAssertTrue(app.staticTexts["recommendations.detail.title"].waitForExistence(timeout: 8))
            XCTAssertTrue(app.buttons["recommendations.detail.chapters"].exists)
            goBackFromDetails()
            XCTAssertTrue(result.waitForExistence(timeout: 8))
            XCTAssertTrue(app.buttons["recommendations.filter.ready"].isSelected)
            XCTAssertEqual(search.value as? String, "DDIA")
        }
    }

    func testFeaturedBookShowsSourcesAndOpensItsQuickGuide() {
        let source = app.staticTexts["recommendations.source"]
        XCTAssertTrue(source.exists)
        XCTAssertTrue(source.label.contains("Hacker News"))
        screenshot("Booklist-source")
        app.buttons["recommendations.filter.all"].tap()
        let featured = app.buttons["featuredRecommendation.OL19293745W"]
        XCTAssertTrue(featured.waitForExistence(timeout: 15))
        featured.tap()
        let title = app.staticTexts["recommendations.detail.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        XCTAssertEqual(title.label, "设计数据密集型应用")
        XCTAssertTrue(app.staticTexts["Hacker News 社区数据"].exists)
        let mentions = app.descendants(matching: .any)["recommendations.detail.mentions"].firstMatch
        XCTAssertNotNil(mentions.label.rangeOfCharacter(from: .decimalDigits))
        let synopsis = app.staticTexts["recommendations.detail.synopsis"]
        XCTAssertTrue(synopsis.waitForExistence(timeout: 8))
        XCTAssertFalse(synopsis.label.isEmpty)
        screenshot("Booklist-published-detail")

        app.buttons["recommendations.detail.overview"].tap()
        let close = app.buttons["ai.summary.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 18))
        XCTAssertTrue(app.buttons["ai.summary.start_reading"].exists)
        close.tap()
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        goBackFromDetails()
        XCTAssertTrue(source.waitForExistence(timeout: 8))
    }

    #if targetEnvironment(simulator)
    func testSearchClearsWhenDiscoverEntersBackground() {
        app.buttons["recommendations.filter.all"].tap()
        let field = app.descendants(matching: .any)["recommendations.search"].firstMatch
        let probe = "readerprivacyxq"
        field.tap()
        field.typeText(probe + "\n")
        XCTAssertEqual(field.value as? String, probe)
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10))
        app.activate()
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        XCTAssertNotEqual(field.value as? String, probe)
        XCTAssertTrue(app.buttons["recommendation.OL1063267W"].waitForExistence(timeout: 20))
    }

    func testReportHideAndRestoreDiscussionAuthor() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "Phone tab navigation")
        app.buttons["recommendations.layout.shelf"].tap()
        app.buttons["recommendations.filter.all"].tap()
        let book = app.buttons["recommendation.OL1063267W"]
        XCTAssertTrue(book.waitForExistence(timeout: 20))
        book.tap()
        XCTAssertTrue(app.staticTexts["recommendations.detail.synopsis"].waitForExistence(timeout: 15))
        let menu = app.buttons["discussion.options.48747497"].firstMatch
        for _ in 0..<10 where !menu.isHittable { app.swipeUp() }
        XCTAssertTrue(menu.isHittable)
        menu.tap()
        let hide = app.buttons["隐藏此作者的发言"].firstMatch
        XCTAssertTrue(hide.waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["举报此条发言"].firstMatch.exists)
        hide.tap()
        XCTAssertTrue(menu.waitForNonExistence(timeout: 5))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.tabBars.buttons["我的"].tap()
        let hiddenAuthors = app.buttons["settings.discussions.hidden"]
        for _ in 0..<8 where !hiddenAuthors.isHittable { app.swipeUp() }
        XCTAssertTrue(hiddenAuthors.isHittable)
        hiddenAuthors.tap()
        XCTAssertTrue(app.staticTexts["vlan121"].waitForExistence(timeout: 5))
        app.buttons["取消隐藏"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["vlan121"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars["我的"].waitForExistence(timeout: 5))
        XCTAssertFalse(hiddenAuthors.exists)
    }
    #endif

    func testHiddenGuideLinksKeepTheBookAndItsDiscussionAvailable() throws {
        guard #available(iOS 16.4, *) else { throw XCTSkip("URL opening requires iOS 16.4") }
        for query in ["lang=en&read=overview", "lang=ja&read=2"] {
            let url = try XCTUnwrap(URL(string: "lanread://recommendation/OL15992072W?\(query)"))
            app.open(url)
            let title = app.staticTexts["recommendations.detail.title"]
            XCTAssertTrue(title.waitForExistence(timeout: 15))
            XCTAssertEqual(title.label, "思考，快与慢")
            XCTAssertTrue(app.staticTexts["recommendations.detail.synopsis"].waitForExistence(timeout: 10))
            XCTAssertFalse(app.buttons["recommendations.detail.overview"].exists)
            XCTAssertFalse(app.buttons["recommendations.detail.chapters"].exists)
            XCTAssertFalse(app.descendants(matching: .any)["recommendations.detail.pending"].firstMatch.exists)
            screenshot("Book-without-guide-" + query)
            let post = app.descendants(matching: .any)["recommendations.detail.post.49395862"].firstMatch
            for _ in 0..<10 where !post.isHittable { app.swipeUp() }
            XCTAssertTrue(post.isHittable)
            goBackFromDetails()
            XCTAssertTrue(title.waitForNonExistence(timeout: 5))
        }
    }

    func testBooksWithoutGuidesHaveDetailsDiscussionsAndRelatedBooks() {
        app.buttons["recommendations.layout.shelf"].tap()
        app.buttons["recommendations.filter.all"].tap()
        let search = app.descendants(matching: .any)["recommendations.search"].firstMatch
        search.tap()
        search.typeText("The Selfish Gene\n")
        let work = app.buttons["recommendation.OL1966488W"]
        XCTAssertTrue(work.waitForExistence(timeout: 15))
        work.tap()
        let title = app.staticTexts["recommendations.detail.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        XCTAssertEqual(title.label, "自私的基因")
        let explicitlyRecommended = app.descendants(matching: .any)["recommendations.detail.explicitlyRecommended"].firstMatch
        XCTAssertNotNil(explicitlyRecommended.label.rangeOfCharacter(from: .decimalDigits))
        // A local title can be opened before the server confirms whether it has a guide.
        XCTAssertTrue(app.staticTexts["recommendations.detail.synopsis"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.descendants(matching: .any)["recommendations.detail.pending"].firstMatch.exists)
        XCTAssertFalse(app.buttons["recommendations.detail.overview"].exists)
        screenshot("Booklist-catalog-detail")

        let post = app.descendants(matching: .any)["recommendations.detail.post.48986093"].firstMatch
        let related = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "recommendations.detail.related.")).firstMatch
        for _ in 0..<10 where !post.isHittable { app.swipeUp() }
        XCTAssertTrue(post.isHittable)
        XCTAssertTrue(post.label.contains("pdonis"))
        screenshot("Booklist-discussion")
        for _ in 0..<12 where !related.isHittable { app.swipeUp() }
        XCTAssertTrue(related.isHittable)
        let relatedTitle = related.label
        related.tap()
        let relatedHeading = app.staticTexts.matching(NSPredicate(
            format: "identifier == %@ AND label == %@", "recommendations.detail.title", relatedTitle
        )).firstMatch
        XCTAssertTrue(relatedHeading.waitForExistence(timeout: 8))
        goBackFromDetails()
        XCTAssertTrue(relatedHeading.waitForNonExistence(timeout: 8))
        XCTAssertEqual(title.label, "自私的基因")
        goBackFromDetails()
        XCTAssertTrue(work.waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["recommendations.layout.shelf"].isSelected)
    }

    func testBookLinksShowDetailsAndSourceInTheSelectedAppLanguage() throws {
        guard #available(iOS 16.4, *) else { throw XCTSkip("URL opening requires iOS 16.4") }
        let url = try XCTUnwrap(URL(string: "lanread://recommendation/OL3267304W"))
        for (language, detailTitle, sourceText) in [
            ("ja", "書籍の詳細", "読者による推薦"),
            ("ko", "책 상세 정보", "독자 토론"),
            ("hi", "किताब का विवरण", "सुझाव"),
        ] {
            app.terminate()
            app.launchArguments = ["-app_language", language]
            app.open(url)
            let consent = app.buttons["ai.consent.decline"]
            if consent.waitForExistence(timeout: 5) { consent.tap() }
            let bar = app.navigationBars[detailTitle]
            XCTAssertTrue(bar.waitForExistence(timeout: 10), language)
            XCTAssertEqual(app.staticTexts["recommendations.detail.title"].label,
                           "Structure and Interpretation of Computer Programs")
            let back = bar.buttons["BackButton"]
            XCTAssertTrue(back.isHittable, language)
            back.tap()
            let source = app.staticTexts["recommendations.source"]
            XCTAssertTrue(source.waitForExistence(timeout: 6), language)
            XCTAssertTrue(source.label.contains("Hacker News"))
            XCTAssertTrue(source.label.contains(sourceText), source.label)
        }
    }

}

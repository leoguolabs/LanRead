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
        search.typeText("SICP\n")
        let result = app.buttons["recommendation.OL3267304W"]
        for mode in ["list", "shelf"] {
            app.buttons["recommendations.layout." + mode].tap()
            XCTAssertTrue(app.buttons["recommendations.filter.ready"].isSelected)
            XCTAssertEqual(search.value as? String, "SICP")
            XCTAssertTrue(result.waitForExistence(timeout: 5))
            XCTAssertTrue(result.label.contains("计算机程序的构造和解释"))
            XCTAssertFalse(app.buttons["recommendation.OL88800W"].exists)
            result.tap()
            XCTAssertTrue(app.staticTexts["recommendations.detail.title"].waitForExistence(timeout: 8))
            XCTAssertTrue(app.buttons["recommendations.detail.chapters"].exists)
            app.navigationBars.buttons.element(boundBy: 0).tap()
            XCTAssertTrue(app.buttons["recommendations.filter.ready"].isSelected)
            XCTAssertEqual(search.value as? String, "SICP")
        }
    }

    func testFeaturedBookShowsSourcesAndOpensItsQuickGuide() {
        let source = app.staticTexts["recommendations.source"]
        XCTAssertTrue(source.exists)
        XCTAssertTrue(source.label.contains("Hacker News"))
        screenshot("Booklist-source")
        let featured = app.buttons["featuredRecommendation.OL3267304W"]
        XCTAssertTrue(featured.waitForExistence(timeout: 15))
        featured.tap()
        let title = app.staticTexts["recommendations.detail.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        XCTAssertEqual(title.label, "计算机程序的构造和解释")
        XCTAssertTrue(app.staticTexts["Hacker News 读者书单"].exists)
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
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(source.waitForExistence(timeout: 8))
    }

    func testBooksWithoutGuidesHaveDetailsDiscussionsAndRelatedBooks() {
        app.buttons["recommendations.layout.shelf"].tap()
        let work = app.buttons["recommendation.OL1063267W"]
        XCTAssertTrue(work.waitForExistence(timeout: 8))
        work.tap()
        let title = app.staticTexts["recommendations.detail.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        XCTAssertEqual(title.label, "人性的弱点")
        XCTAssertTrue(app.descendants(matching: .any)["recommendations.detail.pending"].firstMatch.exists)
        let explicitlyRecommended = app.descendants(matching: .any)["recommendations.detail.explicitlyRecommended"].firstMatch
        XCTAssertNotNil(explicitlyRecommended.label.rangeOfCharacter(from: .decimalDigits))
        XCTAssertTrue(app.staticTexts["recommendations.detail.synopsis"].waitForExistence(timeout: 8))
        screenshot("Booklist-catalog-detail")

        let post = app.descendants(matching: .any)["recommendations.detail.post.48747497"].firstMatch
        let related = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "recommendations.detail.related.")).firstMatch
        for _ in 0..<10 where !post.isHittable { app.swipeUp() }
        XCTAssertTrue(post.isHittable)
        XCTAssertTrue(post.label.contains("vlan121"))
        screenshot("Booklist-discussion")
        for _ in 0..<12 where !related.isHittable { app.swipeUp() }
        XCTAssertTrue(related.isHittable)
        let relatedTitle = related.label
        related.tap()
        XCTAssertEqual(title.label, relatedTitle)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertEqual(title.label, "人性的弱点")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["recommendations.layout.shelf"].isSelected)
    }
    func testBookLinksShowDetailsAndSourceInTheSelectedAppLanguage() throws {
        guard #available(iOS 16.4, *) else { throw XCTSkip("URL opening requires iOS 16.4") }
        let url = try XCTUnwrap(URL(string: "lanread://recommendation/OL3267304W"))
        for (language, detailTitle, sourceText) in [
            ("ja", "書籍の詳細", "推薦データ"),
            ("ko", "책 상세 정보", "추천 데이터"),
            ("hi", "किताब का विवरण", "सुझावों"),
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

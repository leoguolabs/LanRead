//
//  Isla_ReaderUITests.swift
//  LanReadUITests
//
//  Created by 郭亮 on 2025/9/10.
//

import UIKit
import XCTest

final class Isla_ReaderUITests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    @MainActor
    func testExample() throws {
        // UI tests must launch the application that they test.
        let app = XCUIApplication()
        app.launch()

        // Use XCTAssert and related functions to verify your tests produce the correct results.
    }

    @MainActor
    func testFirstReadingUnlocksAchievementBadge() throws {
        XCUIDevice.shared.orientation = UIDevice.current.userInterfaceIdiom == .pad ? .landscapeLeft : .portrait
        let app = XCUIApplication()
        app.launchArguments += [
            "-AppleLanguages", "(zh-Hans)",
            "-AppleLocale", "zh_CN",
            "-app_language", "zh-Hans"
        ]
        app.launch()

        let declineConsent = app.buttons["ai.consent.decline"]
        if declineConsent.waitForExistence(timeout: 5) {
            declineConsent.tap()
        }

        let bookCard = app.buttons["library.book.card"]
        XCTAssertTrue(bookCard.waitForExistence(timeout: 30), "Bundled sample book should be seeded")
        bookCard.tap()

        let startReading = app.buttons["ai.summary.start_reading"]
        XCTAssertTrue(startReading.waitForExistence(timeout: 10), "Summary screen should expose Start Reading")
        startReading.tap()

        let celebration = app.staticTexts["achievement.celebration"]
        XCTAssertTrue(
            celebration.waitForExistence(timeout: 15),
            "First reading should unlock a badge immediately while the reader is still visible"
        )

        let continueButton = app.buttons["achievement.celebration.continue"].firstMatch
        XCTAssertTrue(continueButton.exists)
        continueButton.tap()

        app.terminate()
        app.launch()

        if declineConsent.waitForExistence(timeout: 5) {
            declineConsent.tap()
        }

        let me = app.meTab
        XCTAssertTrue(me.waitForExistence(timeout: 5))
        me.tap()
        let progress = app.buttons["me.progress"]
        XCTAssertTrue(progress.waitForExistence(timeout: 5))
        progress.tap()
        XCTAssertTrue(app.navigationBars["阅读统计"].waitForExistence(timeout: 5))

        XCTAssertFalse(
            celebration.waitForExistence(timeout: 2),
            "The same badge should not be presented again after it has been acknowledged"
        )

        let viewAll = app.buttons["achievement.view_all"]
        for _ in 0..<4 where !viewAll.isHittable { app.swipeUp() }
        XCTAssertTrue(viewAll.isHittable, "Badge summary should be visible on Progress")
        viewAll.tap()

        let gallery = app.scrollViews["achievement.gallery"]
        XCTAssertTrue(gallery.waitForExistence(timeout: 5), "Badge gallery should open")

        let firstSteps = app.buttons["achievement.badge.first_steps"]
        XCTAssertTrue(firstSteps.waitForExistence(timeout: 5), "First Steps badge should appear in the gallery")
        XCTAssertTrue(firstSteps.label.contains("已获得"), "First Steps badge should remain unlocked")
    }

    @MainActor
    func testLaunchPerformance() throws {
        // This measures how long it takes to launch your application.
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}

@MainActor
extension XCUIApplication {
    var mainNavigationButtons: XCUIElementQuery {
        tabBars.firstMatch.exists ? tabBars.buttons : buttons
    }

    var meTab: XCUIElement {
        mainNavigationButtons.matching(NSPredicate(
            format: "identifier == %@ OR label IN %@",
            "person.crop.circle", ["Me", "我的", "マイページ", "마이", "मैं"]
        )).firstMatch
    }
}

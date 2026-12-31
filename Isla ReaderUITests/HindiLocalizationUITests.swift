import UIKit
import XCTest

@MainActor
final class HindiLocalizationUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = UIDevice.current.userInterfaceIdiom == .pad ? .landscapeLeft : .portrait
    }

    func testHindiSelectionPersistsAfterRelaunch() {
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        launch()
        tap(app.meTab)
        chooseLanguage("हिन्दी")
        XCTAssertTrue(app.mainNavigationButtons["लाइब्रेरी"].waitForExistence(timeout: 5))

        app.terminate()
        launch()
        tap(app.mainNavigationButtons["मैं"])
        XCTAssertTrue(app.navigationBars["मैं"].exists)
        chooseLanguage("सिस्टम के अनुसार")
    }

    func testSystemHindiOpensBundledHindiGuide() {
        app.launchArguments += ["-AppleLanguages", "(hi)", "-AppleLocale", "hi_IN", "-app_language", "system"]
        launch()
        XCTAssertTrue(app.mainNavigationButtons["लाइब्रेरी"].waitForExistence(timeout: 8))
        tap(app.buttons["library.import"])
        XCTAssertTrue(app.staticTexts["Files या किसी दूसरे ऐप से EPUB किताबें आयात करें।"].exists)
        tap(app.buttons["रद्द करें"])

        let guide = app.buttons.matching(identifier: "library.book.card")
            .matching(NSPredicate(format: "label CONTAINS %@", "LanRead Quick Start")).firstMatch
        tap(guide)
        tap(app.buttons["ai.summary.start_reading"])
        let achievement = app.buttons["achievement.celebration.continue"].firstMatch
        if achievement.waitForExistence(timeout: 3) { achievement.tap() }
        if !app.buttons["reader.back"].exists {
            let content = app.webViews.firstMatch
            XCTAssertTrue(content.waitForExistence(timeout: 10))
            content.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }

        tap(app.buttons["विषय-सूची"])
        let hindi = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "हिन्दी")).firstMatch
        for _ in 0..<4 where !hindi.isHittable { app.swipeUp() }
        tap(hindi)
        let passage = app.webViews.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@", "LanRead इस्तेमाल करने की मार्गदर्शिका")
        ).firstMatch
        XCTAssertTrue(passage.waitForExistence(timeout: 8))
    }

    private func launch() {
        app.launch()
        let decline = app.buttons["ai.consent.decline"]
        if decline.waitForExistence(timeout: 4) { decline.tap() }
    }

    private func chooseLanguage(_ title: String) {
        let picker = app.buttons["settings.language.picker"]
        tap(picker)
        let choices = app.buttons.matching(NSPredicate(format: "label == %@", title))
        guard let choice = choices.allElementsBoundByIndex.first(where: {
            $0.identifier != "settings.language.picker" &&
            $0.identifier != "settings.translation.picker" && $0.isHittable
        }) else {
            return XCTFail("Could not select \(title)")
        }
        choice.tap()
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 12), "Missing \(element)", file: file, line: line)
        element.tap()
    }
}

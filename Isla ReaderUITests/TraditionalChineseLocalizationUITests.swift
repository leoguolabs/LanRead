import UIKit
import XCTest

@MainActor
final class TraditionalChineseLocalizationUITests: XCTestCase {
    private let app = XCUIApplication()
    private let languagePicker = "settings.language.picker"
    private let translationPicker = "settings.translation.picker"

    override func setUpWithError() throws {
        continueAfterFailure = false
        // XCTest's default interruption handler grants tracking on a fresh simulator.
        addUIInterruptionMonitor(withDescription: "Decline app tracking") { alert in
            guard alert.identifier == "kTCCServiceUserTracking-alert" else { return false }
            let decline = alert.buttons["kTCCServiceUserTracking-deny-button"].firstMatch
            guard decline.exists else { return false }
            decline.tap()
            return true
        }
        XCUIDevice.shared.orientation = UIDevice.current.userInterfaceIdiom == .pad ? .landscapeLeft : .portrait
        app.launchArguments += ["-aiPrivacyPermissionGranted", "NO"]
    }

    func testTraditionalChinesePersistsAndCanSwitchBackToSimplifiedChinese() {
        // Keep app_language out of the launch arguments so the second launch reads the saved choice.
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        launch()
        openSettings()
        choose("English", in: languagePicker)
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))

        choose("繁體中文", in: languagePicker)
        XCTAssertTrue(app.navigationBars["設定"].waitForExistence(timeout: 5))
        XCTAssertTrue(navigationButtons["書架"].waitForExistence(timeout: 5))
        XCTAssertTrue(navigationButtons["推薦"].exists)
        choose("繁體中文", in: translationPicker)
        capture("Traditional Chinese settings")

        app.terminate()
        launch()
        XCTAssertTrue(navigationButtons["書架"].waitForExistence(timeout: 8))
        openSettings()
        XCTAssertTrue(app.navigationBars["設定"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons[translationPicker].label.contains("繁體中文"))

        choose("简体中文", in: languagePicker)
        XCTAssertTrue(app.navigationBars["设置"].waitForExistence(timeout: 5))
        XCTAssertTrue(navigationButtons["书架"].waitForExistence(timeout: 5))
        XCTAssertTrue(navigationButtons["推荐"].exists)
        XCTAssertTrue(app.buttons[translationPicker].label.contains("繁體中文"))
        capture("Simplified interface with Traditional translation")

        choose("跟随系统", in: translationPicker)
        choose("跟随系统", in: languagePicker)
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
    }

    func testSystemTraditionalChineseReadsBundledGuide() {
        app.launchArguments += [
            "-AppleLanguages", "(zh-Hant-TW)", "-AppleLocale", "zh_TW",
            "-app_language", "system", "-bundled_sample_book_seeded_v1", "NO"
        ]
        launch()
        XCTAssertTrue(navigationButtons["書架"].waitForExistence(timeout: 8))
        tap(app.buttons["library.import"])
        XCTAssertTrue(app.staticTexts["從「檔案」或其他 App 匯入 EPUB 電子書。"].waitForExistence(timeout: 5))
        tap(app.buttons["取消"])

        let sample = app.buttons.matching(identifier: "library.book.card")
            .matching(NSPredicate(format: "label CONTAINS %@", "LanRead Quick Start")).firstMatch
        tap(sample)
        tap(app.buttons["ai.summary.start_reading"])
        let achievement = app.buttons["achievement.celebration.continue"].firstMatch
        if achievement.waitForExistence(timeout: 4) { achievement.tap() }

        let reader = app.webViews.firstMatch
        XCTAssertTrue(reader.waitForExistence(timeout: 12))
        if !app.buttons["reader.back"].exists {
            reader.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        tap(app.buttons["目錄"])
        XCTAssertTrue(app.navigationBars["目錄"].waitForExistence(timeout: 5))
        let chapter = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "繁體中文")).firstMatch
        for _ in 0..<4 where !chapter.isHittable { app.swipeUp() }
        tap(chapter)

        // The chapter heading also occurs in the table of contents. Check the rendered body.
        let passage = app.webViews.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@", "畫重點、寫筆記")
        ).firstMatch
        XCTAssertTrue(passage.waitForExistence(timeout: 10))
        capture("Traditional Chinese sample chapter")
    }

    private var navigationButtons: XCUIElementQuery {
        app.tabBars.firstMatch.exists ? app.tabBars.buttons : app.buttons
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func launch() {
        app.launch()
        let decline = app.buttons["ai.consent.decline"].firstMatch
        if decline.waitForExistence(timeout: 4) { decline.tap() }
        let later = app.alerts.buttons.matching(NSPredicate(
            format: "label IN %@", ["Later", "稍后", "稍後", "あとで", "나중에", "बाद में"]
        )).firstMatch
        if later.exists { later.tap() }
    }

    private func openSettings() {
        let settings = navigationButtons.matching(NSPredicate(
            format: "identifier == %@ OR label IN %@",
            "gearshape", ["Settings", "设置", "設定", "설정", "सेटिंग्स"]
        )).firstMatch
        tap(settings)
    }

    private func choose(_ language: String, in pickerID: String) {
        let picker = app.buttons[pickerID]
        for _ in 0..<3 where !picker.isHittable { app.swipeDown() }
        tap(picker)
        // Both the interface and translation pickers can show the selected menu item's label.
        let option = app.buttons.matching(NSPredicate(
            format: "label == %@ AND identifier != %@ AND identifier != %@",
            language, languagePicker, translationPicker
        )).firstMatch
        tap(option)
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 12), "Missing \(element)", file: file, line: line)
        element.tap()
    }
}

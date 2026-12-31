import UIKit
import XCTest

@MainActor
final class SettingsProgressUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = UIDevice.current.userInterfaceIdiom == .pad ? .landscapeLeft : .portrait
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        if !name.contains("testSelectedLanguageChangesNavigationAndSurvivesRelaunch") {
            app.launchArguments += ["-app_language", "en"]
        }
        launch()
    }

    private func launch() {
        app.launch()
        let decline = app.buttons["ai.consent.decline"]
        if decline.waitForExistence(timeout: 4) { decline.tap() }
    }

    private func openMe() {
        let me = app.meTab
        XCTAssertTrue(me.waitForExistence(timeout: 10))
        me.tap()
    }

    private func reveal(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        for _ in 0..<9 {
            if element.exists && element.isHittable && app.frame.insetBy(dx: 0, dy: 55).contains(element.frame.center) {
                return
            }
            app.swipeUp()
        }
        XCTAssertTrue(element.exists && element.isHittable, "Expected a visible control: \(element)", file: file, line: line)
    }

    #if targetEnvironment(simulator)
    func testAdsAndAnalyticsSettingsShowReportEntryAndMetricsStartOff() throws {
        func openChoices() {
            openMe()
            let preferences = app.buttons["settings.privacy.choices"]
            reveal(preferences)
            preferences.tap()
        }

        openChoices()
        XCTAssertFalse(app.switches["privacy.ads.toggle"].exists)
        reveal(app.descendants(matching: .any)["privacy.ads.report"].firstMatch)
        let metrics = app.switches["privacy.metrics.toggle"].firstMatch
        reveal(metrics)
        XCTAssertEqual(metrics.value as? String, "0")
        let control = metrics.switches.firstMatch
        control.tap()
        XCTAssertEqual(metrics.value as? String, "1")
        control.tap()
        XCTAssertEqual(metrics.value as? String, "0")
        app.terminate()
        launch()
        openChoices()
        reveal(metrics)
        XCTAssertEqual(metrics.value as? String, "0")
    }
    #endif

    func testVersionMatchesReleaseInSettingsAndAbout() throws {
        openMe()
        let version = app.staticTexts["settings.version"]
        reveal(version)
        let expectedVersion = try XCTUnwrap(Bundle(for: Self.self).object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String)
        XCTAssertEqual(version.label, expectedVersion)
        app.buttons["About LanRead"].tap()
        let aboutVersion = app.staticTexts["about.version"]
        XCTAssertTrue(aboutVersion.waitForExistence(timeout: 4))
        XCTAssertEqual(aboutVersion.label, "Version \(expectedVersion)")
    }

    func testProgressRangesAndBadgeGallery() {
        XCTAssertTrue(app.mainNavigationButtons["Journal"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.tabBars.buttons["Progress"].exists)
        openMe()
        let progress = app.buttons["me.progress"]
        XCTAssertTrue(progress.waitForExistence(timeout: 5))
        XCTAssertTrue(progress.label.contains("Today"))
        progress.tap()
        XCTAssertTrue(app.navigationBars["Progress"].waitForExistence(timeout: 5))
        for range in ["This Month", "This Year", "This Week"] {
            let segment = app.segmentedControls.buttons[range]
            XCTAssertTrue(segment.waitForExistence(timeout: 4))
            segment.tap()
            XCTAssertTrue(segment.isSelected)
        }
        let gallery = app.buttons["achievement.view_all"]
        reveal(gallery)
        gallery.tap()
        XCTAssertTrue(app.scrollViews["achievement.gallery"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["achievement.badge.first_steps"].exists)

        app.navigationBars["Badge Hall"].buttons["BackButton"].tap()
        XCTAssertTrue(app.navigationBars["Progress"].waitForExistence(timeout: 5))
        app.navigationBars["Progress"].buttons["BackButton"].tap()
        XCTAssertTrue(app.navigationBars["Me"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["settings.language.picker"].waitForExistence(timeout: 5))
    }

    func testProfileNamePersistsAndReadingPreferencesOpen() {
        openMe()
        let profile = app.descendants(matching: .any).matching(identifier: "settings.profile").firstMatch
        XCTAssertTrue(profile.waitForExistence(timeout: 5))
        profile.tap()
        let field = app.textFields["Enter your display name"]
        XCTAssertTrue(field.waitForExistence(timeout: 4))
        field.tap()
        if let previous = field.value as? String, previous != field.placeholderValue {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: previous.count))
        }
        field.typeText("LanRead QA")
        app.terminate()
        launch()
        openMe()
        XCTAssertTrue(profile.waitForExistence(timeout: 5))
        profile.tap()
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertEqual(field.value as? String, "LanRead QA")
        app.navigationBars.buttons["BackButton"].firstMatch.tap()
        let readingPreferences = app.buttons["Reading Preferences"]
        reveal(readingPreferences)
        readingPreferences.tap()
        XCTAssertTrue(app.navigationBars["Reading Preferences"].waitForExistence(timeout: 4))
        XCTAssertEqual(app.sliders.count, 2)
    }

    func testSelectedLanguageChangesNavigationAndSurvivesRelaunch() {
        openMe()
        let picker = app.buttons["settings.language.picker"]
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        func chooseLanguage(_ title: String) {
            for _ in 0..<4 where !picker.isHittable {
                app.swipeDown()
            }
            picker.tap()
            // The menu, current app language and translation-language control can all have the same label.
            let options = app.buttons.matching(NSPredicate(format: "label == %@", title))
            guard let option = options.allElementsBoundByIndex.first(where: {
                $0.identifier != "settings.language.picker" && $0.isHittable
            }) else {
                XCTFail("Could not select \(title) in the open language picker")
                return
            }
            option.tap()
        }
        chooseLanguage("English")
        XCTAssertTrue(app.mainNavigationButtons["Me"].waitForExistence(timeout: 5))
        chooseLanguage("हिन्दी")
        XCTAssertTrue(app.mainNavigationButtons["मैं"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.mainNavigationButtons["लाइब्रेरी"].exists)
        XCTAssertTrue(app.mainNavigationButtons["जर्नल"].exists)
        let translationPicker = app.buttons["settings.translation.picker"]
        translationPicker.tap()
        let hindiTranslation = app.buttons.matching(NSPredicate(format: "label == %@", "हिन्दी"))
            .allElementsBoundByIndex.first { $0.identifier != "settings.translation.picker"
                && $0.identifier != "settings.language.picker" && $0.isHittable }
        guard let hindiTranslation else {
            XCTFail("Hindi was missing from the translation language picker")
            return
        }
        hindiTranslation.tap()
        app.terminate()
        launch()
        openMe()
        XCTAssertTrue(app.navigationBars["मैं"].waitForExistence(timeout: 5))
        XCTAssertTrue(translationPicker.label.contains("हिन्दी"))
        let readingPreferences = app.buttons["पढ़ने की प्राथमिकताएँ"]
        reveal(readingPreferences)
        readingPreferences.tap()
        XCTAssertTrue(app.navigationBars["पढ़ने की प्राथमिकताएँ"].waitForExistence(timeout: 5))
        app.navigationBars.buttons["BackButton"].firstMatch.tap()
        chooseLanguage("简体中文")
        XCTAssertTrue(app.mainNavigationButtons["我的"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.mainNavigationButtons["书架"].exists)
        app.terminate()
        launch()
        app.mainNavigationButtons["我的"].tap()
        XCTAssertTrue(app.navigationBars["我的"].waitForExistence(timeout: 5))
        chooseLanguage("跟随系统")
        XCTAssertTrue(app.mainNavigationButtons["Me"].waitForExistence(timeout: 5))
    }

    func testReminderCanBeEnabledAndDisabled() throws {
        openMe()
        let toggle = app.switches["settings.reminder.toggle"].firstMatch
        reveal(toggle)
        let switchControl = toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
        if toggle.value as? String == "1" { switchControl.tap() }
        switchControl.tap()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.alerts.buttons.matching(NSPredicate(format: "label IN %@", ["Allow", "允许"])).firstMatch
        if allow.waitForExistence(timeout: 3) { allow.tap() }
        let denied = app.alerts["Reading Reminder"]
        if denied.exists {
            XCTAssertTrue(denied.staticTexts["Enable notifications in Settings to receive reading reminders."].exists)
            denied.buttons["Done"].tap()
            XCTAssertEqual(toggle.value as? String, "0")
            throw XCTSkip("The device has denied this test app notification permission")
        }
        let time = app.descendants(matching: .any).matching(identifier: "settings.reminder.time").firstMatch
        XCTAssertTrue(time.waitForExistence(timeout: 5))
        XCTAssertEqual(toggle.value as? String, "1")
        switchControl.tap()
        XCTAssertFalse(time.exists)
        XCTAssertEqual(toggle.value as? String, "0")
    }

    func testNotionConsentCanBeCancelled() throws {
        openMe()
        let notion = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Connect Notion")).firstMatch
        reveal(notion)
        try XCTSkipUnless(notion.label.contains("Not connected"), "Requires a disconnected test profile")
        notion.tap()
        let start = app.buttons["Start Authorization"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        let notice = app.alerts["Before connecting Notion"]
        XCTAssertTrue(notice.waitForExistence(timeout: 4))
        notice.buttons["Cancel"].tap()
        XCTAssertTrue(start.exists)
        app.navigationBars.buttons["Cancel"].tap()
        XCTAssertTrue(notion.waitForExistence(timeout: 4))
        XCTAssertTrue(notion.label.contains("Not connected"))
    }

    func testExportCacheAndCancelClear() {
        openMe()
        let data = app.buttons["Data Management"]
        reveal(data)
        data.tap()
        app.buttons["Export All Reading Data"].tap()
        app.buttons["Start Export"].tap()
        XCTAssertTrue(app.buttons["Share exported file"].waitForExistence(timeout: 8))
        let filename = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'LanRead-' AND label ENDSWITH '.json'")).firstMatch
        XCTAssertTrue(filename.exists)
        app.buttons["Cancel"].tap()
        let cache = app.buttons["Clear Cache"]
        reveal(cache)
        cache.tap()
        let cleared = app.alerts["Cache cleared"]
        XCTAssertTrue(cleared.waitForExistence(timeout: 8))
        cleared.buttons["OK"].tap()
        let clear = app.buttons["Clear All Data"]
        reveal(clear)
        clear.tap()
        XCTAssertTrue(app.buttons["Confirm Clear"].waitForExistence(timeout: 5))
        let confirm = app.buttons["Confirm Clear"]
        if app.buttons["Cancel"].exists {
            app.buttons["Cancel"].tap()
        } else {
            // iOS can present this action as an anchored popover with tap-outside cancellation.
            let dismissRegion = app.otherElements["PopoverDismissRegion"]
            XCTAssertTrue(dismissRegion.waitForExistence(timeout: 3))
            dismissRegion.tap()
        }
        XCTAssertFalse(confirm.exists)
        XCTAssertTrue(clear.isHittable)
    }
}

private extension CGRect {
    var center: CGPoint { CGPoint(x: midX, y: midY) }
}

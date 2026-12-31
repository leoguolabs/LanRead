import UIKit
import XCTest

@MainActor
final class JournalUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
        let tablet = UIDevice.current.userInterfaceIdiom == .pad
        XCUIDevice.shared.orientation = tablet ? .landscapeLeft : .portrait
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-app_language", "en",
                               "-app_theme", tablet ? "dark" : "light", "-aiPrivacyPermissionGranted", "NO",
                               "-aiPrivacySuppressLaunchPrompt", "YES", "-aiPrivacyConsentVersion", "5"]
        openJournal()
    }

    private func openJournal() {
        app.launch()
        let tab = app.mainNavigationButtons["Journal"]
        XCTAssertTrue(tab.waitForExistence(timeout: 12))
        #if targetEnvironment(simulator)
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let decline = system.alerts.buttons.matching(identifier: "kTCCServiceUserTracking-deny-button").firstMatch
        if decline.waitForExistence(timeout: 3) { decline.tap() }
        #endif
        tab.tap()
        XCTAssertTrue(app.buttons["journal.saved"].waitForExistence(timeout: 5))
    }

    private func capture(_ title: String) {
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = title
        image.lifetime = .keepAlways
        add(image)
    }

    func testColumnsSearchFollowAndSave() {
        capture("Journal")
        let topic = app.buttons["journal.topic.history"]
        XCTAssertTrue(topic.waitForExistence(timeout: 4))
        topic.tap()
        let follow = app.buttons["journal.follow.public-domain-review"]
        XCTAssertTrue(follow.waitForExistence(timeout: 4))
        if follow.label == "Unfollow" { follow.tap() }
        follow.tap()
        app.buttons["journal.topic.following"].tap()
        XCTAssertTrue(follow.waitForExistence(timeout: 4))
        XCTAssertEqual(follow.label, "Unfollow")

        let save = app.buttons.matching(identifier: "journal.save.public-domain-review").firstMatch
        if save.label == "Remove from saved" { save.tap() }
        save.tap()
        app.terminate()
        openJournal()
        app.buttons["journal.saved"].tap()
        XCTAssertTrue(save.waitForExistence(timeout: 4))
        XCTAssertEqual(save.label, "Remove from saved")
        capture("Saved article")
        save.tap()
        app.buttons["journal.saved"].tap()
        app.buttons["journal.topic.following"].tap()
        XCTAssertTrue(follow.waitForExistence(timeout: 4))
        follow.tap()
        app.buttons["journal.topic.all"].tap()
        app.buttons["journal.search.toggle"].tap()
        let search = app.textFields["journal.search.field"]
        XCTAssertTrue(search.waitForExistence(timeout: 4))
        search.tap()
        search.typeText("hannah")
        XCTAssertTrue(app.buttons["journal.follow.our-world-in-data"].waitForExistence(timeout: 4))
        XCTAssertFalse(follow.exists)
        app.buttons["journal.search.toggle"].tap()
        app.buttons["journal.details.public-domain-review"].tap()
        XCTAssertGreaterThan(app.buttons.matching(identifier: "journal.save.public-domain-review").count, 1)
        capture("Column details")
    }

    func testSubscriberOrderingAndBlogFilter() {
        app.buttons["journal.filters"].tap()
        let order = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Most subscribers")).firstMatch
        XCTAssertTrue(order.waitForExistence(timeout: 5))
        order.tap()
        let newsletter = app.buttons["journal.follow.james-clear"]
        XCTAssertTrue(newsletter.waitForExistence(timeout: 5))
        XCTAssertTrue(newsletter.isHittable)

        app.buttons["journal.filters"].tap()
        let blogs = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Blog")).firstMatch
        XCTAssertTrue(blogs.waitForExistence(timeout: 5))
        blogs.tap()
        XCTAssertTrue(app.buttons["journal.follow.ness-labs"].waitForExistence(timeout: 5))
        XCTAssertFalse(newsletter.exists)
    }

    func testFilterByPublisherPopularLists() {
        app.buttons["journal.filters"].tap()
        let popular = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == %@ OR label == %@", "journal.popular", "Popular articles only"
        )).firstMatch
        XCTAssertTrue(popular.waitForExistence(timeout: 5))
        popular.tap()
        XCTAssertTrue(app.buttons["journal.follow.our-world-in-data"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["journal.follow.public-domain-review"].exists)
        capture("Popular")
    }

    func testGalleryViewerAndSavedFilter() {
        app.segmentedControls.buttons["Gallery"].tap()
        let wave = app.buttons["journal.gallery.open.45434"]
        XCTAssertTrue(wave.waitForExistence(timeout: 5))
        capture("Gallery")
        wave.tap()
        let close = app.buttons["journal.gallery.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 4))
        let bookmark = app.buttons["journal.gallery.viewer.save"]
        XCTAssertTrue(bookmark.exists)
        capture("Artwork")
        if !bookmark.isSelected { bookmark.tap() }
        close.tap()
        app.buttons["journal.saved"].tap()
        XCTAssertTrue(wave.waitForExistence(timeout: 4))
        app.buttons["journal.gallery.save.45434"].tap()
        XCTAssertTrue(wave.waitForNonExistence(timeout: 4))
        app.buttons["journal.saved"].tap()
        app.buttons["journal.gallery.topic.people"].tap()
        XCTAssertTrue(app.buttons["journal.gallery.open.436532"].waitForExistence(timeout: 4))
        XCTAssertFalse(wave.exists)
        app.meTab.tap()
        XCTAssertTrue(app.buttons["me.progress"].waitForExistence(timeout: 4))
        capture("Me")
        app.buttons["me.progress"].tap()
        XCTAssertTrue(app.navigationBars["Progress"].waitForExistence(timeout: 5))
        capture("Progress")
    }
}

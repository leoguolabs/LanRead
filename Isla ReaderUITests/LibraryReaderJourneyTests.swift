import XCTest
import Vision

@MainActor
final class LibraryReaderJourneyTests: XCTestCase {
    private let app = XCUIApplication()
    private var usesChineseReader: Bool { name.contains("testReadAloudMandarinPlaybackAndControls") }

    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        if name.contains("testSystemHindiDisplaysImportAndReadsBundledGuide") {
            app.launchArguments += ["-AppleLanguages", "(hi)", "-AppleLocale", "hi_IN", "-app_language", "system"]
        } else if usesChineseReader {
            app.launchArguments += ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN", "-app_language", "zh-Hans"]
        } else {
            app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-app_language", "en"]
        }
        if name.contains("testReadAloud") {
            // Keep the offline journey independent of the device owner's online AI choices.
            app.launchArguments += ["-aiPrivacyPermissionGranted", "NO", "-aiPrivacySuppressLaunchPrompt", "YES",
                                    "-aiPrivacyConsentVersion", "5"]
        }
        app.launch()
        if name.contains("testReadAloud") { return }
        let decline = app.buttons["ai.consent.decline"]
        if decline.waitForExistence(timeout: 3) { decline.tap() }
    }

    private var sample: XCUIElement {
        app.buttons.matching(identifier: "library.book.card")
            .matching(NSPredicate(format: "label CONTAINS %@", "LanRead Quick Start")).firstMatch
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 8), "Missing \(element)", file: file, line: line)
        element.tap()
    }

    private func openSampleMenu() {
        XCTAssertTrue(sample.waitForExistence(timeout: 12))
        sample.press(forDuration: 1)
    }

    #if targetEnvironment(simulator)
    func testOnlineGuidePromptsForAIConsentWithoutSendingText() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone)
        openSampleMenu()
        tap(app.buttons["Skimming Mode"])
        let openSettings = app.buttons["ai.access.settings"].firstMatch
        XCTAssertTrue(openSettings.waitForExistence(timeout: 8))
        let achievement = app.buttons["achievement.celebration.continue"]
        if achievement.exists { achievement.tap() }
        XCTAssertTrue(openSettings.isHittable)
        openSettings.tap()
        let decline = app.buttons["ai.consent.decline"].firstMatch
        XCTAssertTrue(decline.waitForExistence(timeout: 5))
        decline.tap()
        XCTAssertTrue(openSettings.waitForExistence(timeout: 5))
    }
    #endif

    func testPortraitDiscoverGuideChaptersAndLibraryCover() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
        func capture(_ name: String) {
            let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            attachment.name = name
            attachment.lifetime = .keepAlways
            add(attachment)
        }

        // The chapter label updates before WebKit has drawn the next page.
        func waitForVisibleBody(_ name: String, file: StaticString = #filePath, line: UInt = #line) throws {
            let deadline = ProcessInfo.processInfo.systemUptime + 8
            var contrast: Int
            repeat {
                let pixels = try chapterBodySample()
                let light = try XCTUnwrap(pixels.max())
                let dark = try XCTUnwrap(pixels.min())
                contrast = Int(light) - Int(dark)
            } while contrast <= 24 && ProcessInfo.processInfo.systemUptime < deadline
            capture(name)
            XCTAssertGreaterThan(contrast, 24, "No chapter body visible in " + name, file: file, line: line)
        }

        let sidebar = app.buttons["Show Sidebar"].firstMatch
        if sidebar.exists { sidebar.tap() }
        tap(app.buttons["Discover"].firstMatch)
        let ready = app.buttons["recommendations.filter.ready"]
        tap(ready)
        XCTAssertTrue(ready.isSelected)

        // The live catalog can add or withdraw guides between releases.
        let availableGuide = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@",
            "recommendation.", "Includes a chapter guide"
        )
        let work = app.buttons.matching(availableGuide).firstMatch
        XCTAssertTrue(work.waitForExistence(timeout: 18))
        work.tap()
        let title = app.staticTexts["recommendations.detail.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        let bookTitle = title.label
        XCTAssertFalse(bookTitle.isEmpty)
        tap(app.buttons["recommendations.detail.chapters"])
        func guidePage(_ number: Int) -> XCUIElement {
            app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "\(number)/[0-9]+")).firstMatch
        }
        let first = guidePage(1)
        XCTAssertTrue(first.waitForExistence(timeout: 18))
        let achievement = app.buttons["achievement.celebration.continue"].firstMatch
        if achievement.waitForExistence(timeout: 5) { achievement.tap() }
        capture("Guide-first")
        app.swipeLeft()
        XCTAssertTrue(guidePage(2).waitForExistence(timeout: 8))
        capture("Guide-second")
        app.swipeRight()
        XCTAssertTrue(first.waitForExistence(timeout: 8))
        let read = app.buttons["Read this chapter"].firstMatch
        if !read.isHittable { app.swipeUp() }
        tap(read)
        let web = app.webViews.firstMatch
        XCTAssertTrue(web.waitForExistence(timeout: 15))
        let chapter = app.staticTexts["reader.chapterTitle"].firstMatch
        XCTAssertTrue(chapter.waitForExistence(timeout: 8))
        XCTAssertLessThan(web.frame.width, web.frame.height)
        try waitForVisibleBody("Reader-start")
        let forward = web.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5))
        let initialTitle = chapter.label
        for turn in 1...3 {
            let previous = chapter.label
            forward.tap()
            let changed = NSPredicate(format: "label != %@ AND label != ''", previous)
            let advanced = XCTNSPredicateExpectation(predicate: changed, object: chapter)
            XCTAssertEqual(XCTWaiter.wait(for: [advanced], timeout: 8), .completed)
            try waitForVisibleBody("Reader-turn-\(turn)")
        }
        for _ in 1...3 { web.swipeRight() }
        XCTAssertEqual(chapter.label, initialTitle)
        try waitForVisibleBody("Reader-return")
        app.terminate()
        app.launch()
        let consent = app.buttons["ai.consent.decline"]
        if consent.waitForExistence(timeout: 4) { consent.tap() }
        if !app.buttons["library.import"].waitForExistence(timeout: 4) {
            tap(app.buttons["Library"].firstMatch)
        }
        // The catalog and the saved guide can capitalize the same title differently.
        let card = app.buttons.matching(identifier: "library.book.card")
            .matching(NSPredicate(format: "label CONTAINS[c] %@", bookTitle)).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 12))
        XCTAssertTrue(card.isHittable)
        let cards = app.buttons.matching(identifier: "library.book.card")
        let neighbor = cards.element(boundBy: 1)
        if neighbor.exists {
            XCTAssertFalse(cards.element(boundBy: 0).frame.intersects(neighbor.frame))
        }
        capture("Library-guide")
        let cover = XCTAttachment(screenshot: card.screenshot())
        cover.name = "Saved-cover"
        cover.lifetime = .keepAlways
        add(cover)

        tap(card)
        tap(app.buttons["ai.summary.start_reading"])
        XCTAssertTrue(web.waitForExistence(timeout: 15))
        XCTAssertTrue(chapter.waitForExistence(timeout: 8))
        XCTAssertFalse(chapter.label.isEmpty)
        try waitForVisibleBody("Reopened-guide")
    }

    func testSearchAuthorNoMatchesAndReset() {
        XCTAssertTrue(sample.waitForExistence(timeout: 12))
        let search = app.textFields["library.search"]
        tap(search)
        search.typeText("LanRead Team")
        XCTAssertTrue(sample.exists)
        search.typeText(" no such author")
        XCTAssertTrue(app.staticTexts["No matching books"].waitForExistence(timeout: 4))
        XCTAssertFalse(sample.exists)
        tap(app.buttons["Clear search and filters"])
        XCTAssertTrue(sample.waitForExistence(timeout: 4))
    }

    func testLibraryTitleAndImportShareRowAboveSearch() {
        let title = app.staticTexts["library.title"]
        let add = app.buttons["library.import"]
        let search = app.textFields["library.search"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        XCTAssertTrue(add.isHittable)
        XCTAssertEqual(title.label, "Library")
        XCTAssertGreaterThanOrEqual(add.frame.height, 44)
        XCTAssertGreaterThanOrEqual(add.frame.width, 44)
        XCTAssertGreaterThan(title.frame.width, 90)
        XCTAssertLessThan(title.frame.maxX, add.frame.minX)
        XCTAssertEqual(title.frame.midY, add.frame.midY, accuracy: 3)
        XCTAssertLessThanOrEqual(add.frame.maxY, search.frame.minY)
    }

    func testImportSheetAdvertisesEPUBAndCancels() {
        tap(app.buttons["library.import"])
        XCTAssertTrue(app.staticTexts["Import EPUB books from Files or another app."].exists)
        XCTAssertTrue(app.buttons["Choose from Files app"].exists)
        tap(app.buttons["Cancel"])
        XCTAssertTrue(sample.waitForExistence(timeout: 5))
    }

    func testBookDetailsFavoritesAndFilter() {
        openSampleMenu()
        tap(app.buttons["Book Info"])
        XCTAssertTrue(app.staticTexts["LanRead Team"].waitForExistence(timeout: 4))
        tap(app.buttons["Done"])

        openSampleMenu()
        let initiallyFavorite = app.buttons["Remove from Favorites"].exists
        tap(app.buttons[initiallyFavorite ? "Remove from Favorites" : "Add to Favorites"])
        tap(app.buttons["library.filter"])
        tap(app.buttons["Favorites"])
        XCTAssertEqual(sample.exists, !initiallyFavorite)

        tap(app.buttons["library.filter"])
        tap(app.buttons["All"])
        openSampleMenu()
        tap(app.buttons[initiallyFavorite ? "Add to Favorites" : "Remove from Favorites"])
        XCTAssertTrue(sample.waitForExistence(timeout: 5))
    }

    private func showReaderToolbar() {
        let back = app.buttons["reader.back"]
        if !back.exists {
            let content = app.webViews.firstMatch
            XCTAssertTrue(content.waitForExistence(timeout: 12))
            content.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        XCTAssertTrue(back.waitForExistence(timeout: 6))
    }

    private func openSampleReader(showToolbar: Bool = true) {
        if name.contains("testReadAloud"), !sample.waitForExistence(timeout: 5) || !sample.isHittable {
            let search = app.textFields[usesChineseReader ? "搜索书籍或作者" : "Search books or authors"]
            tap(search)
            search.typeText("LanRead Quick Start")
        }
        tap(sample)
        tap(app.buttons["ai.summary.start_reading"])
        let achievement = app.buttons["achievement.celebration.continue"].firstMatch
        if achievement.waitForExistence(timeout: 5) { achievement.tap() }
        if showToolbar { showReaderToolbar() }
    }

    func testSystemHindiDisplaysImportAndReadsBundledGuide() {
        XCTAssertTrue(app.tabBars.buttons["लाइब्रेरी"].waitForExistence(timeout: 8))
        tap(app.buttons["library.import"])
        XCTAssertTrue(app.staticTexts["Files या किसी दूसरे ऐप से EPUB किताबें आयात करें।"].exists)
        tap(app.buttons["रद्द करें"])

        openSampleReader()
        tap(app.buttons["विषय-सूची"])
        let hindi = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "हिन्दी")).firstMatch
        for _ in 0..<4 where !hindi.isHittable {
            app.swipeUp()
        }
        tap(hindi)
        let passage = app.webViews.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@", "LanRead इस्तेमाल करने की मार्गदर्शिका")
        ).firstMatch
        XCTAssertTrue(passage.waitForExistence(timeout: 8))
    }

    private func openEnglishChapterForSwipeTests() {
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCUIDevice.shared.orientation = .landscapeLeft
        }
        openSampleReader(showToolbar: false)
        let web = app.webViews.firstMatch
        XCTAssertTrue(web.waitForExistence(timeout: 12))
        XCTAssertFalse(app.buttons["Table of Contents"].exists)
        web.swipeDown()
        tap(app.buttons["Table of Contents"])
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "User Guide (English)")).firstMatch)
        if app.buttons["reader.back"].exists {
            web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        XCTAssertTrue(app.buttons["reader.back"].waitForNonExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["reader.page.0"].waitForExistence(timeout: 10))
    }

    func testSwipeDownOpensBookmarksAndContentsAcrossReadingSurface() {
        openEnglishChapterForSwipeTests()
        let web = app.webViews.firstMatch
        let contents = app.buttons["Table of Contents"]
        let bookmarks = app.buttons["Bookmarks"]
        let chapter = app.staticTexts["reader.chapterTitle"]
        XCTAssertTrue(chapter.waitForExistence(timeout: 5))
        let chapterTitle = chapter.label
        XCTAssertTrue(chapterTitle.contains("User Guide (English)"))

        let columnCount = UIDevice.current.userInterfaceIdiom == .pad ? 2 : 1
        let footers = (0..<columnCount).map { app.staticTexts["reader.page.\($0)"] }
        let pages = footers.map { $0.label }
        var starts = [
            ("left text", web.coordinate(withNormalizedOffset: CGVector(dx: 0.22, dy: 0.32))),
            ("center", web.coordinate(withNormalizedOffset: CGVector(dx: 0.50, dy: 0.42))),
            ("right text", web.coordinate(withNormalizedOffset: CGVector(dx: 0.76, dy: 0.55))),
            ("page margin", web.coordinate(withNormalizedOffset: CGVector(dx: 0.985, dy: 0.46))),
            ("chapter heading", chapter.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.72)))
        ]
        if columnCount == 2 {
            let topMargin = web.coordinate(withNormalizedOffset: CGVector(dx: 0.72, dy: 0))
                .withOffset(CGVector(dx: 0, dy: -8))
            starts.append(("top margin above the pages", topMargin))
        }
        for (region, start) in starts {
            XCTContext.runActivity(named: "Open toolbar from \(region)") { _ in
                XCTAssertFalse(contents.exists)
                start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 6, dy: 74)))
                XCTAssertTrue(contents.waitForExistence(timeout: 5))
                XCTAssertTrue(contents.isHittable)
                XCTAssertTrue(bookmarks.isHittable)
                web.swipeDown()
                XCTAssertTrue(contents.isHittable)
                XCTAssertTrue(bookmarks.isHittable)
                XCTAssertEqual(chapter.label, chapterTitle)
                XCTAssertEqual(footers.map { $0.label }, pages)
                web.coordinate(withNormalizedOffset: CGVector(dx: 0.50, dy: 0.50)).tap()
                XCTAssertTrue(contents.waitForNonExistence(timeout: 5))
                XCTAssertEqual(footers.map { $0.label }, pages)
            }
        }

        web.swipeDown()
        tap(bookmarks)
        XCTAssertTrue(app.navigationBars["Bookmarks"].waitForExistence(timeout: 5))
        tap(app.buttons["Done"])
        tap(contents)
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "日本語")).firstMatch)
        let japanese = NSPredicate(format: "label CONTAINS %@", "日本語")
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: japanese, object: chapter)], timeout: 8), .completed)
    }

    private func returnToFirstPage(in web: XCUIElement, footer: XCUIElement) {
        // The reader restores the last page of a previously opened chapter.
        while !footer.label.hasPrefix("1 / ") {
            let before = footer.label
            web.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.52)).tap()
            let moved = NSPredicate(format: "label != %@", before)
            XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: moved, object: footer)], timeout: 5), .completed)
        }
    }

    private func captureSpeech(_ name: String) {
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }

    private func expectSpeechValue(_ value: String, on element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        let updated = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [updated], timeout: 5), .completed,
                       "Expected \(value), found \(String(describing: element.value))", file: file, line: line)
    }

    private func selectSpeechOption(_ label: String, file: StaticString = #filePath, line: UInt = #line) {
        let option = app.buttons[label]
        // A SwiftUI menu can expose a button before its opening animation accepts taps.
        XCTAssertTrue(option.waitForExistence(timeout: 8), "Missing \(label)", file: file, line: line)
        XCTAssertTrue(option.wait(for: \.isHittable, toEqual: true, timeout: 5), file: file, line: line)
        option.tap()
        XCTAssertTrue(option.waitForNonExistence(timeout: 5), "Menu still shows \(label)", file: file, line: line)
    }

    func testReadAloudMandarinPlaybackAndControls() throws {
        openSampleReader()
        tap(app.buttons["目录"])
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "使用指南（简体中文）")).firstMatch)
        let web = app.webViews.firstMatch
        let footer = app.staticTexts["reader.page.0"]
        XCTAssertTrue(footer.waitForExistence(timeout: 10))
        if app.buttons["reader.back"].exists {
            web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        returnToFirstPage(in: web, footer: footer)
        showReaderToolbar()
        XCTAssertEqual(app.buttons["reader.speech.start"].label, "朗读")
        captureSpeech("Reader toolbar")
        tap(app.buttons["reader.speech.start"])
        let playing = app.buttons["reader.speech.playing"]
        let paused = app.buttons["reader.speech.paused"]
        let voice = app.buttons["reader.speech.voice"]
        let speed = app.buttons["reader.speech.speed"]
        XCTAssertTrue(playing.waitForExistence(timeout: 30))
        let originalVoice = try XCTUnwrap(voice.value as? String)
        XCTAssertTrue(["Lin", "Wei", "Jun"].contains(originalVoice))
        captureSpeech("Mandarin playback")
        tap(playing)
        XCTAssertTrue(paused.waitForExistence(timeout: 5))
        let originalSpeed = try XCTUnwrap(speed.value as? String)
        let newSpeed = originalSpeed == "1.25×" ? "1.5×" : "1.25×"
        tap(speed)
        selectSpeechOption(newSpeed)
        expectSpeechValue(newSpeed, on: speed)
        let newVoice = originalVoice == "Lin" ? "Wei" : "Lin"
        tap(voice)
        selectSpeechOption(newVoice)
        expectSpeechValue(newVoice, on: voice)
        let position = try XCTUnwrap(paused.value as? String)
        tap(app.buttons["reader.speech.next"])
        XCTAssertNotEqual(paused.value as? String, position)
        tap(app.buttons["reader.speech.previous"])
        XCTAssertEqual(paused.value as? String, position)
        tap(paused)
        XCTAssertTrue(playing.waitForExistence(timeout: 20))
        XCTAssertEqual(voice.value as? String, newVoice)
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5))
        XCTAssertFalse(app.wait(for: .runningBackgroundSuspended, timeout: 8))
        app.activate()
        XCTAssertTrue(playing.waitForExistence(timeout: 20))
        XCTAssertNotEqual(playing.value as? String, position)
        captureSpeech("Resumed from background")
        tap(playing)
        tap(voice)
        selectSpeechOption(originalVoice)
        expectSpeechValue(originalVoice, on: voice)
        tap(speed)
        selectSpeechOption(originalSpeed)
        expectSpeechValue(originalSpeed, on: speed)
        tap(app.buttons["reader.speech.stop"])
        XCTAssertTrue(footer.waitForExistence(timeout: 5))
    }

    func testReadAloudSelectionStopsAtEndAndManualTurnStopsPlayback() {
        openEnglishChapterForSwipeTests()
        let web = app.webViews.firstMatch
        let footer = app.staticTexts["reader.page.0"]
        returnToFirstPage(in: web, footer: footer)
        let passage = web.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "This sample is interactive")).firstMatch
        XCTAssertTrue(passage.waitForExistence(timeout: 8))
        let start = passage.coordinate(withNormalizedOffset: CGVector(dx: 0.24, dy: 0.12))
        let end = passage.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.8))
        start.press(forDuration: 0.8, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.2)
        let selection = app.buttons["reader.speech.selection"]
        XCTAssertTrue(selection.waitForExistence(timeout: 6))
        captureSpeech("Selection actions")
        tap(selection)
        let stop = app.buttons["reader.speech.stop"]
        XCTAssertTrue(app.buttons["reader.speech.playing"].waitForExistence(timeout: 8))
        captureSpeech("Reading selection")
        XCTAssertTrue(stop.waitForNonExistence(timeout: 30))
        XCTAssertTrue(footer.waitForExistence(timeout: 5))
        showReaderToolbar()
        tap(app.buttons["reader.speech.start"])
        XCTAssertTrue(app.buttons["reader.speech.playing"].waitForExistence(timeout: 25))
        let voice = app.buttons["reader.speech.voice"]
        XCTAssertTrue(["Nora", "Arthur"].contains(voice.value as? String ?? ""))
        captureSpeech("English playback")
        web.swipeLeft()
        XCTAssertTrue(stop.waitForNonExistence(timeout: 5))
        XCTAssertTrue(footer.waitForExistence(timeout: 5))
        XCTAssertFalse(footer.label.hasPrefix("1 / "))
    }

    func testReadAloudFollowsTheNextPage() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone)
        openEnglishChapterForSwipeTests()
        let web = app.webViews.firstMatch
        let footer = app.staticTexts["reader.page.0"]
        returnToFirstPage(in: web, footer: footer)
        let first = web.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "3-minute start")).firstMatch
        XCTAssertTrue(first.isHittable)
        showReaderToolbar()
        tap(app.buttons["reader.speech.start"])
        let playing = app.buttons["reader.speech.playing"]
        XCTAssertTrue(playing.waitForExistence(timeout: 25))
        let speed = app.buttons["reader.speech.speed"]
        let originalSpeed = try XCTUnwrap(speed.value as? String)
        tap(speed)
        selectSpeechOption("2×")
        expectSpeechValue("2×", on: speed)
        XCTAssertTrue(first.wait(for: \.isHittable, toEqual: false, timeout: 55))
        tap(playing)
        captureSpeech("Followed text onto next page")
        tap(speed)
        selectSpeechOption(originalSpeed)
        expectSpeechValue(originalSpeed, on: speed)
        tap(app.buttons["reader.speech.stop"])
        XCTAssertTrue(footer.waitForExistence(timeout: 5))
        XCTAssertTrue(footer.label.hasPrefix("2 / "), footer.label)
        returnToFirstPage(in: web, footer: footer)
    }

    func testReaderSwipeDirectionAndTextSelection() {
        openEnglishChapterForSwipeTests()
        let web = app.webViews.firstMatch
        let footer = app.staticTexts["reader.page.0"]
        returnToFirstPage(in: web, footer: footer)
        let firstPage = footer.label
        let contents = app.buttons["Table of Contents"]
        let start = web.coordinate(withNormalizedOffset: CGVector(dx: 0.52, dy: 0.40))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 22)))
        XCTAssertFalse(contents.exists)
        web.swipeUp()
        XCTAssertFalse(contents.exists)
        XCTAssertEqual(footer.label, firstPage)

        web.swipeLeft()
        let next = UIDevice.current.userInterfaceIdiom == .pad ? 3 : 2
        let nextPage = NSPredicate(format: "label BEGINSWITH %@", "\(next) / ")
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: nextPage, object: footer)], timeout: 5), .completed)
        XCTAssertFalse(contents.exists)
        web.swipeRight()
        let returned = NSPredicate(format: "label == %@", firstPage)
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: returned, object: footer)], timeout: 5), .completed)
        XCTAssertFalse(contents.exists)

        let passage = web.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "3-minute start")).firstMatch
        XCTAssertTrue(passage.waitForExistence(timeout: 5))
        passage.press(forDuration: 1)
        XCTAssertTrue(app.buttons["Add Note"].waitForExistence(timeout: 5))
        XCTAssertFalse(contents.exists)
        XCTAssertEqual(footer.label, firstPage)
    }

    func testReaderTurnsPagesWithEdgeTapsAndSwipes() {
        openSampleReader()
        tap(app.buttons["Table of Contents"])
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "User Guide (English)")).firstMatch)
        let content = app.webViews.firstMatch
        let firstPage = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "1 / [0-9]+")).firstMatch
        let secondPage = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "2 / [0-9]+")).firstMatch
        XCTAssertTrue(firstPage.waitForExistence(timeout: 6))

        content.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.45)).tap()
        XCTAssertTrue(secondPage.waitForExistence(timeout: 5))
        content.swipeRight()
        XCTAssertTrue(firstPage.waitForExistence(timeout: 5))
        content.swipeLeft()
        XCTAssertTrue(secondPage.waitForExistence(timeout: 5))
        content.coordinate(withNormalizedOffset: CGVector(dx: 0.06, dy: 0.45)).tap()
        XCTAssertTrue(firstPage.waitForExistence(timeout: 5))
    }

    func testPhoneReaderDragAndChapterRoundTrips() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone)
        openEnglishChapterForSwipeTests()
        let web = app.webViews.firstMatch
        let footer = app.staticTexts["reader.page.0"]
        let chapter = app.staticTexts["reader.chapterTitle"]
        returnToFirstPage(in: web, footer: footer)
        let initialTitle = chapter.label
        let initialPage = footer.label
        let pageCount = try XCTUnwrap(Int(initialPage.components(separatedBy: " / ").last ?? ""))
        XCTAssertGreaterThan(pageCount, 2)
        let original = try chapterBodySample()

        func checkPage(_ number: Int) {
            let expected = "\(number) / \(pageCount)"
            let matches = NSPredicate(format: "label == %@", expected)
            let page = XCTNSPredicateExpectation(predicate: matches, object: footer)
            XCTAssertEqual(XCTWaiter.wait(for: [page], timeout: 4), .completed)
            XCTAssertEqual(chapter.label, initialTitle)
        }

        func drag(from x: CGFloat, to end: CGFloat, speed: CGFloat, hold: TimeInterval = 0) {
            let start = web.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.51))
            let finish = web.coordinate(withNormalizedOffset: CGVector(dx: end, dy: 0.51))
            start.press(
                forDuration: 0.04, thenDragTo: finish,
                withVelocity: XCUIGestureVelocity(rawValue: speed),
                thenHoldForDuration: hold
            )
        }

        XCTContext.runActivity(named: "Reader slow horizontal drags") { _ in
            drag(from: 0.88, to: 0.19, speed: 285)
            checkPage(2)
            drag(from: 0.19, to: 0.88, speed: 285)
            checkPage(1)
            drag(from: 0.76, to: 0.26, speed: 425, hold: 0.25)
            checkPage(2)
            drag(from: 0.24, to: 0.74, speed: 425, hold: 0.25)
            checkPage(1)
            drag(from: 0.55, to: 0.46, speed: 125, hold: 0.12)
            checkPage(1)
            drag(from: 0.27, to: 0.81, speed: 450)
            checkPage(1)
        }
        XCTAssertLessThan(difference(try chapterBodySample(), original), 2)
        for index in 2...pageCount {
            web.swipeLeft(velocity: .fast)
            checkPage(index)
        }
        let last = try chapterBodySample()
        XCTAssertGreaterThan(difference(last, original), 4)

        let crossAndReturn = {
            web.swipeLeft()
            let japanese = NSPredicate(format: "label CONTAINS %@", "日本語")
            let next = XCTNSPredicateExpectation(predicate: japanese, object: chapter)
            XCTAssertEqual(XCTWaiter.wait(for: [next], timeout: 4), .completed)
            XCTAssertTrue(footer.label.hasPrefix("1 / "))
            web.swipeRight()
            checkPage(pageCount)
        }
        if #available(iOS 26, *) {
            let options = XCTMeasureOptions()
            options.iterationCount = 2
            measure(metrics: [XCTHitchMetric(application: app)], options: options, block: crossAndReturn)
        } else {
            crossAndReturn()
        }
        XCTAssertLessThan(difference(try chapterBodySample(), last), 2)
        for index in (1..<pageCount).reversed() {
            web.swipeRight(velocity: .fast)
            checkPage(index)
        }
        XCTAssertLessThan(difference(try chapterBodySample(), original), 2)
        XCTAssertFalse(app.buttons["Table of Contents"].exists)
    }

    func testIPadLandscapeSpreadTurnsRotatesAndResumes() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
        XCUIDevice.shared.orientation = .landscapeLeft
        openSampleReader()
        tap(app.buttons["Table of Contents"])
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "User Guide (English)")).firstMatch)

        let web = app.webViews.firstMatch
        let back = app.buttons["reader.back"]
        if back.exists {
            web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            XCTAssertTrue(back.waitForNonExistence(timeout: 6))
        }
        let left = app.staticTexts["reader.page.0"]
        let right = app.staticTexts["reader.page.1"]
        func showsPage(_ number: Int, on footer: XCUIElement) -> Bool {
            let matches = NSPredicate(format: "exists == true AND label BEGINSWITH %@", "\(number) / ")
            return XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: matches, object: footer)], timeout: 6) == .completed
        }
        // WebKit can expose offscreen columns through accessibility. Inspect the printed lines
        // in the screenshot so the assertions follow what a reader actually sees.
        func printedLines(in columns: ClosedRange<CGFloat>) throws -> [String] {
            let screen = XCUIScreen.main.screenshot().image
            let image = UIGraphicsImageRenderer(size: screen.size).image { _ in screen.draw(at: .zero) }
            let request = VNRecognizeTextRequest()
            request.recognitionLanguages = ["en-US"]
            try VNImageRequestHandler(cgImage: XCTUnwrap(image.cgImage)).perform([request])
            return (request.results ?? []).filter {
                columns.contains($0.boundingBox.midX) && (0.06...0.96).contains($0.boundingBox.midY)
            }.sorted { $0.boundingBox.midY > $1.boundingBox.midY }
                .compactMap { $0.topCandidates(1).first?.string.lowercased() }
        }
        let leftColumn: ClosedRange<CGFloat> = 0...0.49
        let rightColumn: ClosedRange<CGFloat> = 0.51...1
        XCTAssertTrue(left.waitForExistence(timeout: 10))
        while (Int(left.label.components(separatedBy: " / ").first ?? "") ?? 1) > 1 {
            let prior = left.label
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.55)).tap()
            let changed = NSPredicate(format: "label != %@", prior)
            XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: changed, object: left)], timeout: 5), .completed)
        }
        XCTAssertTrue(showsPage(1, on: left))
        XCTAssertTrue(showsPage(2, on: right))
        let spread = XCUIScreen.main.screenshot()
        let screenshot = XCTAttachment(screenshot: spread)
        screenshot.name = "iPad landscape spread"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        try assertFullHeightBinding(in: spread.image)
        let opening = "3-minute start"
        let openingLines = try printedLines(in: leftColumn)
        XCTAssertTrue(openingLines.contains { $0.contains(opening) }, "Left page: \(openingLines)")
        let facing = try printedLines(in: rightColumn)
        XCTAssertFalse(facing.isEmpty)
        XCTAssertFalse(facing.contains { $0.contains(opening) })

        app.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.55)).tap()
        XCTAssertTrue(showsPage(3, on: left))
        let newLines = try printedLines(in: leftColumn)
        XCTAssertFalse(newLines.contains { $0.contains(opening) })
        // The running chapter title is visible lower on some physical iPads. Anchor to body text.
        let firstLine = try XCTUnwrap(newLines.first { !$0.contains("lanread user guide") })
        let nextPassage = firstLine.split(separator: " ").prefix(4).joined(separator: " ")
        XCTAssertFalse(nextPassage.isEmpty)
        web.swipeRight()
        XCTAssertTrue(showsPage(1, on: left))
        XCTAssertTrue(try printedLines(in: leftColumn).contains { $0.contains(opening) })
        web.swipeLeft()
        XCTAssertTrue(showsPage(3, on: left))

        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(right.waitForNonExistence(timeout: 6))
        XCTAssertTrue(try printedLines(in: 0...1).joined(separator: " ").contains(nextPassage),
                      "The first passage on the spread should still be visible: \(nextPassage)")
        XCUIDevice.shared.orientation = .landscapeRight
        XCTAssertTrue(showsPage(3, on: left))
        XCTAssertTrue(try printedLines(in: leftColumn).joined(separator: " ").contains(nextPassage))

        showReaderToolbar()
        tap(app.buttons["reader.back"])
        app.terminate()
        app.launch()
        let decline = app.buttons["ai.consent.decline"]
        if decline.waitForExistence(timeout: 3) { decline.tap() }
        openSampleReader()
        web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(back.waitForNonExistence(timeout: 6))
        XCTAssertTrue(showsPage(3, on: left))
        XCTAssertTrue(try printedLines(in: leftColumn).joined(separator: " ").contains(nextPassage))

        let total = try XCTUnwrap(Int(left.label.components(separatedBy: " / ").last ?? ""))
        let lastSpread = (total - 1) / 2 * 2 + 1
        let forward = app.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.55))
        for page in stride(from: 5, through: lastSpread, by: 2) {
            forward.tap()
            XCTAssertTrue(showsPage(page, on: left))
        }
        let finalLines = try printedLines(in: leftColumn)
        forward.tap()
        XCTAssertTrue(showsPage(1, on: left))
        web.swipeRight()
        XCTAssertTrue(showsPage(lastSpread, on: left))
        let restored = NSPredicate { _, _ in
            (try? printedLines(in: leftColumn)) == finalLines
        }
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: restored, object: nil)],
                                      timeout: 12), .completed)
    }

    func testIPadTurnsBetweenVisibleChapterBodies() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
        XCUIDevice.shared.orientation = .landscapeLeft
        openSampleReader()
        tap(app.buttons["Table of Contents"])
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "日本語")).firstMatch)
        let web = app.webViews.firstMatch
        if app.buttons["reader.back"].exists {
            web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            XCTAssertTrue(app.buttons["reader.back"].waitForNonExistence(timeout: 6))
        }
        let left = app.staticTexts["reader.page.0"]
        let first = NSPredicate(format: "label BEGINSWITH %@", "1 / ")
        let backward = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.55))
        let forward = app.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.55))
        XCTAssertTrue(left.waitForExistence(timeout: 10))
        while !first.evaluate(with: left) {
            let prior = left.label
            backward.tap()
            let moved = NSPredicate(format: "label != %@", prior)
            XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: moved, object: left)], timeout: 8), .completed)
        }
        let japanese = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "日本語 -")).firstMatch
        XCTAssertTrue(japanese.waitForExistence(timeout: 10))
        let firstPageImage = try chapterBodySample()
        let japaneseStart = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        japaneseStart.name = "Japanese chapter first spread"
        japaneseStart.lifetime = .keepAlways
        add(japaneseStart)
        backward.tap()
        XCTAssertTrue(japanese.waitForNonExistence(timeout: 10))
        let english = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "User Guide (English)")).firstMatch
        XCTAssertTrue(english.waitForExistence(timeout: 10))
        let lastPageImage = try chapterBodySample()
        let englishEnd = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        englishEnd.name = "English chapter last spread"
        englishEnd.lifetime = .keepAlways
        add(englishEnd)
        XCTAssertGreaterThan(difference(lastPageImage, firstPageImage), 4)
        forward.tap()
        XCTAssertTrue(japanese.waitForExistence(timeout: 10))
        func waitForBody(_ expected: [UInt8], until deadline: TimeInterval) throws -> Double {
            var differenceFromTarget: Double
            repeat {
                differenceFromTarget = difference(try chapterBodySample(), expected)
            } while differenceFromTarget > 2 && ProcessInfo.processInfo.systemUptime < deadline
            return differenceFromTarget
        }
        var timings: [String] = []
        for _ in 0..<3 {
            for (name, tap, expected) in [("backward", backward, lastPageImage), ("forward", forward, firstPageImage)] {
                let start = ProcessInfo.processInfo.systemUptime
                tap.tap()
                let differenceFromTarget = try waitForBody(expected, until: start + 8)
                XCTAssertLessThanOrEqual(differenceFromTarget, 2, "The destination chapter must be visibly drawn")
                let elapsed = ProcessInfo.processInfo.systemUptime - start
                timings.append(String(format: "%@ %.0f ms", name, elapsed * 1000))
            }
        }
        let timing = XCTAttachment(string: timings.joined(separator: "\n"))
        timing.name = "Tap to matching chapter screenshot"
        timing.lifetime = .keepAlways
        add(timing)

        // Measure actual compositor hitches during repeated physical swipes across the boundary.
        let roundTrip: () -> Void = {
            do {
                web.swipeRight()
                XCTAssertLessThanOrEqual(try waitForBody(lastPageImage, until: ProcessInfo.processInfo.systemUptime + 1), 2)
                web.swipeLeft()
                XCTAssertLessThanOrEqual(try waitForBody(firstPageImage, until: ProcessInfo.processInfo.systemUptime + 1), 2)
            } catch {
                XCTFail("Could not read the chapter screenshot: \(error)")
            }
        }
        if #available(iOS 26, *) {
            let options = XCTMeasureOptions()
            options.iterationCount = 3
            measure(metrics: [XCTHitchMetric(application: app)], options: options, block: roundTrip)
        } else {
            roundTrip()
        }
    }

    private func assertFullHeightBinding(in screen: UIImage) throws {
        let upright = UIGraphicsImageRenderer(size: screen.size).image { _ in screen.draw(at: .zero) }
        let image = try XCTUnwrap(upright.cgImage)
        XCTAssertGreaterThan(image.width, image.height)
        let center = image.width / 2
        for row in [0, 2, image.height / 2, image.height - 3, image.height - 1] {
            let strip = try XCTUnwrap(image.cropping(to: CGRect(x: center - 40, y: row, width: 81, height: 1)))
            var pixels = [UInt8](repeating: 0, count: 81)
            try pixels.withUnsafeMutableBytes { bytes in
                let context = try XCTUnwrap(CGContext(data: bytes.baseAddress, width: 81, height: 1,
                    bitsPerComponent: 8, bytesPerRow: 81, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0))
                context.draw(strip, in: CGRect(x: 0, y: 0, width: 81, height: 1))
            }
            XCTAssertGreaterThan(Int(min(pixels[0], pixels[80])) - Int(pixels[40]), 5,
                                 "The binding should be visible at screen row \(row)")
        }
    }

    // Compare only the body of the spread. Updating the chapter title or footer is not a completed turn.
    private func chapterBodySample() throws -> [UInt8] {
        let screen = XCUIScreen.main.screenshot().image
        let upright = UIGraphicsImageRenderer(size: screen.size).image { _ in screen.draw(at: .zero) }
        let image = try XCTUnwrap(upright.cgImage)
        let bounds = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        let body = try XCTUnwrap(image.cropping(to: bounds.insetBy(dx: bounds.width * 0.04, dy: bounds.height * 0.12)))
        let width = 128, height = 72
        var pixels = [UInt8](repeating: 0, count: width * height)
        try pixels.withUnsafeMutableBytes { bytes in
            let context = try XCTUnwrap(CGContext(data: bytes.baseAddress, width: width, height: height,
                bitsPerComponent: 8, bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0))
            context.interpolationQuality = .high
            context.draw(body, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return pixels
    }

    private func difference(_ lhs: [UInt8], _ rhs: [UInt8]) -> Double {
        let total = zip(lhs, rhs).reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) }
        return Double(total) / Double(lhs.count)
    }

    func testReaderChapterBookmarkAndSettings() {
        openSampleReader()
        tap(app.buttons["Table of Contents"])
        let japanese = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "日本語")).firstMatch
        tap(japanese)
        showReaderToolbar()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "日本語")).firstMatch.exists)

        let initiallyBookmarked = app.buttons["Remove bookmark"].exists
        if initiallyBookmarked { tap(app.buttons["Remove bookmark"]) }
        tap(app.buttons["Add bookmark"])
        XCTAssertTrue(app.buttons["Remove bookmark"].waitForExistence(timeout: 4))
        tap(app.buttons["Bookmarks"])
        XCTAssertTrue(app.navigationBars["Bookmarks"].exists)
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "日本語")).firstMatch
        tap(row)
        showReaderToolbar()
        XCTAssertTrue(app.buttons["Remove bookmark"].exists)
        if !initiallyBookmarked { tap(app.buttons["Remove bookmark"]) }

        tap(app.buttons["Reading Settings"])
        XCTAssertTrue(app.navigationBars["Reading Settings"].exists)
        XCTAssertEqual(app.sliders.count, 2)
        tap(app.buttons["Done"])
        tap(app.buttons["Highlights & Notes"])
        XCTAssertTrue(app.buttons["Export"].waitForExistence(timeout: 5))
    }

    func testSelectionNotePersistsAndOpensShareSheet() throws {
        openSampleReader()
        tap(app.buttons["Table of Contents"])
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "User Guide (English)")).firstMatch)
        let source = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "3-minute start")).firstMatch
        XCTAssertTrue(source.waitForExistence(timeout: 6))
        if app.buttons["reader.back"].exists {
            app.webViews.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        source.press(forDuration: 1)
        tap(app.buttons["Add Note"])
        let note = "QA note " + UUID().uuidString.prefix(8)
        let editor = app.textViews.firstMatch
        tap(editor)
        editor.typeText(String(note))
        tap(app.buttons["Save"])
        let celebration = app.buttons["achievement.celebration.continue"].firstMatch
        if celebration.waitForExistence(timeout: 3) { celebration.tap() }

        app.terminate()
        app.launch()
        let decline = app.buttons["ai.consent.decline"]
        if decline.waitForExistence(timeout: 3) { decline.tap() }
        openSampleMenu()
        tap(app.buttons["Highlights & Notes"])
        // SwiftUI can expose the note as a button or static text depending on the OS.
        let row = app.cells.containing(NSPredicate(format: "label == %@", String(note))).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 6))
        tap(row.buttons["Share Note"])
        XCTAssertTrue(app.navigationBars["Share Preview"].waitForExistence(timeout: 10))
        tap(app.buttons["Share Image"])
        let shareActions = app.descendants(matching: .any).matching(
            NSPredicate(format: "label IN %@", ["Copy", "Save to Files", "Save Image"])
        ).firstMatch
        XCTAssertTrue(shareActions.waitForExistence(timeout: 6))
    }
}

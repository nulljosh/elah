import XCTest

/// Goes through the story the way a person would. `.github/workflows/walk.yml` records the screen while it runs.
final class StoryWalk: XCTestCase {
    /// This bundle carries the app's version, so What's New never covers the screen, whatever the release.
    private static let version = Bundle(for: StoryWalk.self).infoDictionary?["CFBundleShortVersionString"] as? String ?? ""

    @MainActor func testTheStoryPlaysThroughAndItsVerseOpens() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-pro.early", "YES", "-welcomed", "YES", "-seenVersion", Self.version, "-storyTime", "0"]
        app.launch()
        // not -tab today: a launch flag outranks what the app saves, so opening the verse could not leave that tab
        let today = tab("Today", app)
        XCTAssertTrue(today.waitForExistence(timeout: 60), "the app opened")
        press(today)

        let card = app.buttons.matching(NSPredicate(format: "label CONTAINS 'favourite verses'")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 60), "the story's card is on Today")
        for _ in 0..<6 where !card.isHittable { scrollDown(app) }
        press(card)

        let play = app.buttons["Play"]
        XCTAssertTrue(play.waitForExistence(timeout: 30), "the player opened")
        press(play)
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 30), "it is playing")
        // the whole two minutes: the button turns back to Play by itself at the end
        XCTAssertTrue(play.waitForExistence(timeout: 300), "it plays to the end")

        let forward = app.buttons["Forward 15 seconds"]
        press(forward)
        press(forward)
        let verse = app.buttons["Leviticus 19:18 KJV"]   // looked for once the story stands still: playing, it is up for ten seconds
        XCTAssertTrue(verse.waitForExistence(timeout: 30), "skipping lands on the verse")
        press(verse)
        let header = app.buttons["Choose book and chapter, now Leviticus 19"]
        XCTAssertTrue(header.waitForExistence(timeout: 30), "the reader opened at the verse")
        sleep(3)
    }

    /// Three tabs, and the two screens that stopped being tabs. The Mac was checked by hand; this is for the narrow screens,
    /// where one more toolbar button can fold the rest away.
    @MainActor func testSearchSavedAndTheMapAreReachable() throws {
        #if os(macOS)
        throw XCTSkip("the Mac's toolbar has room")
        #endif
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-pro.early", "YES", "-welcomed", "YES", "-seenVersion", Self.version]
        app.launch()

        for name in ["Home", "Search", "Listen", "Reading Settings"] {
            let button = app.buttons[name].firstMatch
            XCTAssertTrue(button.waitForExistence(timeout: 60) && button.isHittable, "\(name) is on the Bible's toolbar")
        }
        let title = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Choose book and chapter'")).firstMatch
        XCTAssertTrue(title.isHittable, "the chapter's title is on the toolbar")
        sleep(2)
        press(app.buttons["Search"].firstMatch)
        let done = app.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 30), "search opened")
        sleep(3)
        press(done)

        press(app.buttons["Reading Settings"].firstMatch)
        let version = app.buttons.matching(NSPredicate(format: "label CONTAINS 'King James' OR value CONTAINS 'King James'")).firstMatch
        XCTAssertTrue(version.waitForExistence(timeout: 30), "the version can be changed on an iPhone")
        sleep(2)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.15)).tap()   // outside the sheet, and left of the iPad's popover
        XCTAssertTrue(app.sliders["Text size"].waitForNonExistence(timeout: 10), "the Reading sheet closed")   // not the version: an iPad shows that on the toolbar too

        press(app.buttons["Today"].firstMatch)
        sleep(3)
        let saved = app.buttons.matching(NSPredicate(format: "label CONTAINS 'keep it here' OR label CONTAINS 'Bookmarks, highlights'")).firstMatch
        for _ in 0..<8 where !saved.isHittable { app.swipeUp() }
        press(saved)
        XCTAssertTrue(done.waitForExistence(timeout: 30), "Saved opened")
        sleep(3)
        press(done)

        press(app.buttons["Map"].firstMatch)
        XCTAssertTrue(app.descendants(matching: .any)["Cross reference map"].waitForExistence(timeout: 60), "the Map drew")
        sleep(3)
    }

    /// Tapped beside the word, where a finger lands: the whole blue pill has to answer, not only its text.
    @MainActor func testTheWalkthroughAnswersAnywhereOnItsButton() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-pro.early", "YES", "-welcomed", "NO", "-seenVersion", "", "-tab", "bible", "-jumpVerse", "0"]   // at the top, wherever another test left the reader
        app.launch()

        let next = app.buttons["Next"]
        XCTAssertTrue(next.waitForExistence(timeout: 60), "the walkthrough is up")
        sleep(1)
        let side = next.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5))
        #if os(macOS)
        side.click()
        #else
        side.tap()
        #endif
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Press and hold a verse' OR value BEGINSWITH 'Press and hold a verse'")).firstMatch.waitForExistence(timeout: 10), "it moved to step two")
    }

    /// Without Pro the Map offers the plans instead of drawing for touch, and Settings offers them too.
    @MainActor func testTheMapZoomsAndGoesBack() {
        let app = XCUIApplication()
        app.launchArguments = ["-pro.early", "YES", "-welcomed", "YES", "-seenVersion", Self.version, "-tab", "map"]
        app.launch()
        let chart = app.descendants(matching: .any)["Cross reference map"].firstMatch
        XCTAssertTrue(chart.waitForExistence(timeout: 30))
        let whole = app.buttons["Whole Bible"]
        #if !os(macOS)   // XCTest cannot pinch on a Mac
        chart.pinch(withScale: 4, velocity: 2)
        XCTAssertTrue(whole.waitForExistence(timeout: 10), "a pinch zooms")
        press(whole)
        XCTAssertTrue(whole.waitForNonExistence(timeout: 10))
        #endif
        press(app.buttons["Zoom in"])
        XCTAssertTrue(whole.waitForExistence(timeout: 10), "so does the button")
    }

    @MainActor func testWithoutProTheMapOffersThePlans() throws {
        #if os(macOS)
        throw XCTSkip("an unsigned Mac build has no App Store receipt, so nothing is locked")
        #endif
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-welcomed", "YES", "-seenVersion", Self.version, "-tab", "map", "-pro.early", "NO", "-pro.last", "NO"]
        app.launch()
        XCTAssertTrue(app.buttons["Get Elah Pro"].waitForExistence(timeout: 60), "the Map is locked")
        sleep(3)
        press(app.buttons["Settings"].firstMatch)
        XCTAssertTrue(app.buttons["Restore Purchases"].waitForExistence(timeout: 30), "Settings can restore")
        sleep(3)
    }

    /// A tab is a button on iPhone and iPad and a radio button in a Mac's toolbar.
    @MainActor private func tab(_ name: String, _ app: XCUIApplication) -> XCUIElement {
        #if os(macOS)
        app.radioButtons[name].firstMatch
        #else
        app.buttons[name].firstMatch
        #endif
    }

    @MainActor private func scrollDown(_ app: XCUIApplication) {
        #if os(macOS)
        app.scrollViews.firstMatch.scroll(byDeltaX: 0, deltaY: -400)
        #else
        app.swipeUp()
        #endif
    }

    /// What was on screen when a check failed, for the log.
    override func record(_ issue: XCTIssue) {
        if !describing {   // reading the screen can fail too
            describing = true
            MainActor.assumeIsolated { print(XCUIApplication().debugDescription) }
            describing = false
        }
        super.record(issue)   // last: this can end the test
    }
    private var describing = false

    @MainActor private func press(_ element: XCUIElement) {
        #if os(macOS)
        element.click()
        #else
        element.tap()
        #endif
    }
}

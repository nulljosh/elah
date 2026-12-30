import XCTest

/// Goes through the story the way a person would. `.github/workflows/walk.yml` records the screen while it runs.
final class StoryWalk: XCTestCase {
    @MainActor func testTheStoryPlaysThroughAndItsVerseOpens() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-welcomed", "YES", "-seenVersion", "2.5.0", "-tab", "today", "-storyTime", "0"]
        app.launch()

        let card = app.buttons.matching(NSPredicate(format: "label CONTAINS 'favourite verses'")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 60), "the story's card is on Today")
        for _ in 0..<6 where !card.isHittable { app.swipeUp() }
        press(card)

        let play = app.buttons["Play"]
        XCTAssertTrue(play.waitForExistence(timeout: 30), "the player opened")
        press(play)
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 30), "it is playing")
        let verse = app.buttons["Leviticus 19:18 KJV"]
        XCTAssertTrue(verse.waitForExistence(timeout: 120), "a quoted verse offers to open")
        // the whole two minutes: the button turns back to Play by itself at the end
        XCTAssertTrue(play.waitForExistence(timeout: 300), "it plays to the end")

        let forward = app.buttons["Forward 15 seconds"]
        press(forward)
        press(forward)
        XCTAssertTrue(verse.waitForExistence(timeout: 30), "skipping lands on the verse")
        press(verse)
        let header = app.buttons["Choose book and chapter, now Leviticus 19"]
        XCTAssertTrue(header.waitForExistence(timeout: 30), "the reader opened at the verse")
        sleep(3)
    }

    @MainActor private func press(_ element: XCUIElement) {
        #if os(macOS)
        element.click()
        #else
        element.tap()
        #endif
    }
}

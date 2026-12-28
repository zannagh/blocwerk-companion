import XCTest

/// The boulder page and the calendar at the largest text size, and the same places at the usual one. Sample data, no server.
@MainActor
final class LargestTextUITests: XCTestCase {
    private let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testTheAttemptButtonsStandBelowEachOther() {
        let app = openBoulder(largest)
        let attempt = app.buttons["Attempt"].firstMatch
        let send = app.buttons["Send"].firstMatch
        let flash = app.buttons["Flash"].firstMatch
        scroll(app, to: flash)
        keep(app, "bar-largest")
        XCTAssertLessThanOrEqual(attempt.frame.maxY, send.frame.minY)
        XCTAssertLessThanOrEqual(send.frame.maxY, flash.frame.minY)
        XCTAssertEqual(attempt.frame.width, flash.frame.width, accuracy: 1)
    }

    func testTheAttemptButtonsStandBesideEachOtherAtTheUsualSize() {
        let app = openBoulder()
        let attempt = app.buttons["Attempt"].firstMatch
        let send = app.buttons["Send"].firstMatch
        scroll(app, to: attempt)
        keep(app, "bar-usual")
        XCTAssertEqual(attempt.frame.minY, send.frame.minY, accuracy: 1)
        XCTAssertLessThan(attempt.frame.maxX, send.frame.minX)
    }

    func testTheBetaVideosTitleStartsAtTheLeft() {
        let app = openBoulder(largest)
        let title = app.staticTexts["Beta Videos"].firstMatch
        scroll(app, to: title)
        keep(app, "beta-largest")
        // It takes two lines at this size: both begin at the same edge.
        let image = title.screenshot().image
        guard let first = image.firstInk(from: 0, to: 0.5), let second = image.firstInk(from: 0.5, to: 1) else {
            return XCTFail("the title is not in the picture")
        }
        XCTAssertEqual(first, second, accuracy: 6, "the two lines do not begin at the same edge")
    }

    func testTheRestOfTheBoulderPageHasRoomForItsWords() {
        let app = openBoulder(largest)
        let kickboard = app.staticTexts["All kickboard holds are on"].firstMatch
        let hands = app.staticTexts["Hands follow feet"].firstMatch
        scroll(app, to: hands)
        keep(app, "chips-largest")
        XCTAssertLessThanOrEqual(kickboard.frame.maxY, hands.frame.minY)
        let project = app.buttons["Project"].firstMatch
        let favourite = app.buttons["Favourite"].firstMatch
        scroll(app, to: favourite)
        keep(app, "marks-largest")
        XCTAssertLessThanOrEqual(project.frame.maxY, favourite.frame.minY)
        let words = app.staticTexts["Your rating"].firstMatch
        let star = app.buttons["1 star"].firstMatch
        scroll(app, to: star)
        keep(app, "rating-largest")
        XCTAssertLessThanOrEqual(words.frame.maxY, star.frame.minY)
    }

    /// For the pictures: the names are hidden from VoiceOver, `ContributionGridTests` measures them.
    func testTheCalendar() {
        for (name, size) in [("usual", []), ("largest", largest)] {
            let app = launch(["-bwInitialTab", "activity", "-bwActivityFixtures", "YES"] + size)
            // A square of the last weeks; the names stand below it, so there is room left under it.
            let day = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Dec 20 '")).firstMatch
            XCTAssertTrue(day.waitForExistence(timeout: 20))
            scroll(app, to: day, below: 200)
            keep(app, "calendar-\(name)")
        }
    }

    // MARK: Helpers

    private func openBoulder(_ more: [String] = []) -> XCUIApplication {
        launch([
            "-bwInitialTab", "walls", "-bwWallFixtures", "YES",
            "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenBoulder", "7ec12dff-470d-4173-a9fd-e5addb1db58c",
        ] + more)
    }

    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn"] + arguments
        app.launch()
        return app
    }

    /// Wholly between the screen's top and the bottom bar, once the page has stopped moving.
    private func scroll(_ app: XCUIApplication, to element: XCUIElement, below: CGFloat = 0) {
        XCTAssertTrue(app.buttons["Activity"].firstMatch.waitForExistence(timeout: 20))
        for _ in 0..<15 {
            RunLoop.current.run(until: Date().addingTimeInterval(0.7))
            if element.exists, element.frame.minY >= 100, element.frame.maxY + below <= app.buttons["Activity"].firstMatch.frame.minY {
                return
            }
            app.swipeUp(velocity: .slow)
        }
        XCTFail("\(element) did not come into view")
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

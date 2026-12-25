import XCTest

/// The pages a wall admin's notifications open, as links at launch (`-bwOpenLink`).
@MainActor
final class WallNoticeUITests: XCTestCase {
    private static let wall = "https://blocwerk.invalid/walls/5c97d764-de30-4729-876a-057113711c6a"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testTheUpdatesReviewOpensOverItsWall() {
        let app = launch("\(Self.wall)/update")
        XCTAssertTrue(app.staticTexts["Review the update"].waitForExistence(timeout: 20), "the review did not open")
        XCTAssertTrue(app.buttons["Same hold"].waitForExistence(timeout: 10), "no item to answer")
        XCTAssertFalse(app.buttons["Close"].exists, "a page has no Close")
        keep(app, "notice-update")
        app.buttons["Back"].firstMatch.tap()
        // The wall's own way in is still a sheet.
        let banner = app.buttons["Review the update"]
        XCTAssertTrue(banner.waitForExistence(timeout: 15), "the wall is not under it")
        for _ in 0..<6 where !banner.isHittable {
            app.swipeUp(velocity: .slow)
        }
        banner.tap()
        XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 10))
        keep(app, "notice-update-sheet")
    }

    /// Nothing waits at first; the second notification comes while the page is open.
    func testASecondNotificationReadsThePageAgain() {
        let app = launch("\(Self.wall)/update", ["-bwUpdateLater", "YES", "-bwOpenLinkAgain", "YES"])
        XCTAssertTrue(app.staticTexts["No update of this wall is waiting for its review."].waitForExistence(timeout: 20))
        keep(app, "notice-update-none")
        XCTAssertTrue(app.buttons["Same hold"].waitForExistence(timeout: 20), "the page kept its old answer")
    }

    func testTheReportsOpenOverTheirWall() {
        let app = launch("\(Self.wall)/reports")
        XCTAssertTrue(app.staticTexts["Reports"].waitForExistence(timeout: 20), "the reports did not open")
        XCTAssertTrue(app.switches["Show handled reports"].exists)
        keep(app, "notice-reports")
        app.buttons["Back"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Review the update"].waitForExistence(timeout: 15), "the wall is not under it")
    }

    /// Starts on Activity: the link brings the Walls tab up itself.
    private func launch(_ link: String, _ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "activity",
            "-bwWallFixtures", "YES", "-bwOpenLink", link,
        ] + more
        app.launch()
        return app
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

import XCTest

/// The wall page's line about the first photo and the 3D scan, with its button. Sample data, no server.
@MainActor
final class WallStandingUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAFailedHoldSearchIsSaidWithItsRetry() {
        let app = launch("photoFailed")
        let line = app.staticTexts["Your wall and photo are saved. Hold detection did not finish."]
        XCTAssertTrue(line.waitForExistence(timeout: 60))
        XCTAssertTrue(app.buttons["Retry hold detection"].exists)
    }

    func testAReceivedScanIsStartedFromTheLine() {
        let app = launch("received")
        let start = app.buttons["Start processing"].firstMatch
        XCTAssertTrue(start.waitForExistence(timeout: 60))
        start.tap()
        XCTAssertTrue(app.staticTexts["Process this scan"].waitForExistence(timeout: 10), "the sheet did not open")
    }

    func testAScanThatNoRetryCuresLeadsToTheScanner() {
        let app = launch("scanAgain")
        let again = app.buttons["Scan again"].firstMatch
        XCTAssertTrue(again.waitForExistence(timeout: 60))
        XCTAssertFalse(app.buttons["Retry"].exists)
        keep(app, "scan-again-line")
        again.tap()
        XCTAssertTrue(app.staticTexts["Record a scan"].waitForExistence(timeout: 10), "the scan tool did not open")
        keep(app, "scan-again-tool")
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        (picture.name, picture.lifetime) = (name, .keepAlways)
        add(picture)
    }

    private func launch(_ standing: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwWallPage", "overview", "-bwWallStanding", standing,
        ]
        app.launch()
        return app
    }
}

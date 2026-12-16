import XCTest

/// "Create Wall" opens as before: the wall photo card and Create Wall. "Scan it instead" is one tap away and renames the
/// button; "Take a photo instead" leads back. The fixtures' admin service has no create route, so the walls themselves
/// (and leaving and coming back to a scan-first wall) are covered by the unit tests.
@MainActor
final class WallCreateStartUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testThePhotoCardOpensAsBeforeAndScanIsOneTapAway() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedIn",
            "-bwWallFixtures", "YES",
        ]
        app.launch()
        let newWall = app.buttons["New Wall"].firstMatch
        XCTAssertTrue(newWall.waitForExistence(timeout: 20), "no New Wall")
        newWall.tap()

        XCTAssertTrue(app.buttons["Choose a photo"].waitForExistence(timeout: 10), "the photo card is not shown on open")
        XCTAssertFalse(app.buttons["Scan it"].exists, "a start choice is asked before the photo card")
        XCTAssertTrue(app.buttons["Create Wall"].exists)

        app.buttons["Scan it instead"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Create Wall and scan"].waitForExistence(timeout: 5), "Scan it did not rename the button")
        XCTAssertFalse(app.buttons["Choose a photo"].exists, "the photo card stayed with Scan it")

        app.buttons["Take a photo instead"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Choose a photo"].waitForExistence(timeout: 5), "no way back to the photo")
        XCTAssertTrue(app.buttons["Create Wall"].exists)
    }
}

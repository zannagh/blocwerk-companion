import XCTest

/// "Create Wall" offers "Take a photo" and "Scan it" side by side, neither chosen first. Take a photo shows the wall
/// photo card as before; Scan it says what follows and renames the button; each leads back to the other. The fixtures'
/// admin service has no create route, so the walls themselves are made in the unit tests.
@MainActor
final class WallCreateStartUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testBothStartsAreOfferedAndEachLeadsToTheOther() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedIn",
            "-bwWallFixtures", "YES",
        ]
        app.launch()
        let newWall = app.buttons["New Wall"].firstMatch
        XCTAssertTrue(newWall.waitForExistence(timeout: 20), "no New Wall")
        newWall.tap()

        let photo = app.buttons["Take a photo"].firstMatch
        let scan = app.buttons["Scan it"].firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 10), "no Take a photo")
        XCTAssertTrue(scan.exists && scan.isEnabled, "no Scan it (the simulator has the mock scan)")
        XCTAssertTrue(app.buttons["Create Wall"].exists)

        photo.tap()
        XCTAssertTrue(app.buttons["Choose a photo"].waitForExistence(timeout: 5), "the photo card did not open")
        app.buttons["Scan it instead"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Create Wall and scan"].waitForExistence(timeout: 5), "Scan it did not rename the button")
        XCTAssertFalse(app.buttons["Choose a photo"].exists, "the photo card stayed with Scan it")

        app.buttons["Take a photo instead"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Choose a photo"].waitForExistence(timeout: 5), "no way back to the photo")
        XCTAssertTrue(app.buttons["Create Wall"].exists)
    }
}

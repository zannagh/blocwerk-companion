import XCTest

/// The wall's border on the sample wall: removed, and brought back by undo.
@MainActor
final class WallBorderUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testTheBorderIsRemovedAndBroughtBack() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "border",
        ]
        app.launch()
        let remove = app.buttons["Remove border"]
        XCTAssertTrue(remove.waitForExistence(timeout: 60), "the border page did not open")
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        attach(app, "border")

        remove.tap()
        XCTAssertTrue(app.buttons["Draw the border"].waitForExistence(timeout: 5), "the border is still there")
        XCTAssertTrue(app.buttons["Save"].isEnabled)
        attach(app, "no border")

        app.buttons["Undo"].firstMatch.tap()
        XCTAssertTrue(remove.waitForExistence(timeout: 5), "undo did not bring the border back")
        XCTAssertFalse(app.buttons["Save"].isEnabled)
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

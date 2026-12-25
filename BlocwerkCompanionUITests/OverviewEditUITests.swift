import XCTest

/// The pencil on the overview's photo: into the hold editor on the photo that is shown, and back. Keeps a picture of each.
@MainActor
final class OverviewEditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testFromTheOverviewIntoTheEditorAndBack() {
        XCUIDevice.shared.appearance = .light
        goInAndBack("light")
    }

    func testFromTheOverviewIntoTheEditorAndBackInTheDark() {
        XCUIDevice.shared.appearance = .dark
        goInAndBack("dark")
    }

    func testAMemberWhoMayNotEditHasNoPencil() {
        let app = launch(["-bwPlainMember", "YES"])
        XCTAssertTrue(app.buttons["Show all holds"].firstMatch.waitForExistence(timeout: 60), "the overview did not show")
        XCTAssertFalse(app.buttons["Edit holds"].exists)
        keep("overview-member", of: app)
    }

    private func goInAndBack(_ name: String) {
        let app = launch()
        let pencil = app.buttons["Edit holds"].firstMatch
        XCTAssertTrue(pencil.waitForExistence(timeout: 60), "the overview has no pencil")
        keep("overview-\(name)", of: app)
        app.buttons["Panel to the right"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Panel to the left"].firstMatch.waitForExistence(timeout: 5))
        pencil.tap()
        XCTAssertTrue(app.staticTexts["Photo 2 of 2"].waitForExistence(timeout: 20), "the editor is not on the photo that was shown")
        XCTAssertTrue(app.buttons["Layers and highlights"].firstMatch.waitForExistence(timeout: 10))
        keep("overview-\(name)-editor", of: app)
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Layers and highlights"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(pencil.waitForExistence(timeout: 5), "the way back does not lead to the overview")
        XCTAssertTrue(app.buttons["Panel to the left"].exists, "the overview forgot its photo")
    }

    private func keep(_ name: String, of app: XCUIApplication) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }

    private func launch(_ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a",
        ] + more
        app.launch()
        return app
    }
}

import XCTest

/// What the hold editor shows of the holds by itself and by its layers, with a picture of each step.
@MainActor
final class HoldSeeingUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testTheMarksThePocketAndThePullDirections() {
        let app = launch()
        keep("see-marks", of: app)
        app.buttons["Layers and highlights"].firstMatch.tap()
        let count = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", "without a colour")).firstMatch
        XCTAssertTrue(count.waitForExistence(timeout: 10), "the sheet does not count the holds")
        keep("see-sheet", of: app)
        let pulls = app.switches["Pull directions"].firstMatch
        app.swipeUp()
        XCTAssertTrue(pulls.waitForExistence(timeout: 5), "there is no switch for the pull directions")
        pulls.tap()
        XCTAssertEqual(pulls.value as? String, "1", "the switch stays off")
        keep("see-sheet-below", of: app)
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(pulls.waitForNonExistence(timeout: 5), "the sheet stays")
        keep("see-pulls", of: app)
        // The hold in the fifth row, right of the middle.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.622, dy: 0.584)).tap()
        XCTAssertTrue(app.buttons["Let go of this hold"].waitForExistence(timeout: 5), "no hold is picked")
        keep("see-pull-picked", of: app)
        app.buttons["Let go of this hold"].tap()
        app.buttons["Layers and highlights"].firstMatch.tap()
        let usage = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Usage,")).firstMatch
        XCTAssertTrue(usage.waitForExistence(timeout: 10), "the sheet did not show")
        usage.tap()
        XCTAssertTrue(app.buttons["Next hold"].waitForExistence(timeout: 5), "the highlight did not show")
        keep("see-pulls-usage", of: app)
    }

    private func keep(_ name: String, of app: XCUIApplication) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES", "-bwHoldChanges", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "holds",
        ]
        app.launch()
        XCTAssertTrue(app.buttons["Layers and highlights"].firstMatch.waitForExistence(timeout: 60), "the editor did not show")
        return app
    }
}

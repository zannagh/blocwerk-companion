import XCTest

/// Undo and Redo of the hold editor say what they did, and the Shape tool tilts an outline. Keeps a
/// picture of each step.
@MainActor
final class HoldUndoUITests: XCTestCase {
    /// Where the walk brings the hold it picks.
    private let middle = CGVector(dx: 0.5, dy: 0.47)

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testUndoSaysWhatItDid() {
        let app = launch()
        pickAHold(in: app)
        app.buttons["Changed"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Save 1 change"].waitForExistence(timeout: 5), "the mark is no change")
        app.buttons["Undo"].firstMatch.tap()
        let undone = app.staticTexts["Undone: marking a hold as changed"].firstMatch
        XCTAssertTrue(undone.waitForExistence(timeout: 3), "undo says nothing")
        keep("undo-says", of: app)
        XCTAssertTrue(undone.waitForNonExistence(timeout: 12), "the words stay")
        app.buttons["Redo"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Redone: marking a hold as changed"].firstMatch.waitForExistence(timeout: 3), "redo says nothing")
    }

    func testAnOutlineIsTiltedAndThatIsUndone() {
        let app = launch()
        pickAHold(in: app)
        app.buttons["Shape"].firstMatch.tap()
        let tilt = app.buttons["Tilt"].firstMatch
        XCTAssertTrue(tilt.waitForExistence(timeout: 5), "the Shape tool has no tilt")
        keep("shape-points", of: app)
        tilt.tap()
        let hold = app.coordinate(withNormalizedOffset: middle)
        hold.press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.5)), withVelocity: .slow, thenHoldForDuration: 0.5)
        XCTAssertTrue(app.buttons["Save 1 change"].waitForExistence(timeout: 5), "the drag did not tilt the outline")
        keep("shape-tilted", of: app)
        app.buttons["Eraser"].firstMatch.tap()
        keep("shape-eraser", of: app)
        app.buttons["Undo"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Undone: changing the outline"].firstMatch.waitForExistence(timeout: 3), "undo names another step")
        keep("shape-undone", of: app)
    }

    private func pickAHold(in app: XCUIApplication) {
        app.buttons["Layers and highlights"].firstMatch.tap()
        let usage = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Usage,")).firstMatch
        XCTAssertTrue(usage.waitForExistence(timeout: 10), "the sheet did not show")
        usage.tap()
        XCTAssertTrue(app.buttons["Next hold"].waitForExistence(timeout: 5), "the highlight did not show")
        app.buttons["Next hold"].tap()
        XCTAssertTrue(app.buttons["Let go of this hold"].waitForExistence(timeout: 5), "no hold is picked")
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

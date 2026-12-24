import XCTest

/// The hold editor's Shape tool on the sample wall, whose middle hold is a circle: a point dragged slowly, one removed,
/// the outline smoothed, and all of it undone.
@MainActor
final class OutlinePointsUITests: XCTestCase {
    private let top = CGVector(dx: 0.5, dy: 0.459)

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAPointIsMovedAndRemovedAndTheOutlineSmoothed() {
        let app = launch()
        let photo = app.otherElements.matching(NSPredicate(format: "label BEGINSWITH %@", "Panel photo with")).firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 60), "the editor did not open")
        app.buttons["Shape"].firstMatch.tap()
        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let more = app.buttons["More for this outline"]
        XCTAssertTrue(more.waitForExistence(timeout: 5), "the hold was not picked")
        let undo = app.buttons["Undo"].firstMatch, save = app.buttons["Save 1 change"]

        // A finger that rests and goes away again moves nothing.
        photo.coordinate(withNormalizedOffset: top).press(forDuration: 0.6)
        XCTAssertTrue(app.buttons["Remove point"].waitForExistence(timeout: 5), "the point was not picked")
        XCTAssertFalse(undo.isEnabled, "resting on a point changed the outline")

        let up = photo.coordinate(withNormalizedOffset: top).withOffset(CGVector(dx: 0, dy: -60))
        photo.coordinate(withNormalizedOffset: top).press(forDuration: 0.3, thenDragTo: up, withVelocity: .slow, thenHoldForDuration: 0.3)
        XCTAssertTrue(save.waitForExistence(timeout: 5), "the drag changed nothing")
        app.buttons["Remove point"].tap()
        XCTAssertTrue(app.buttons["Remove point"].waitForNonExistence(timeout: 5), "the point is still picked")

        more.tap()
        app.buttons["Smooth it"].tap()
        more.tap()
        XCTAssertTrue(app.buttons["Back to corners"].waitForExistence(timeout: 5), "the outline is not smooth")
        app.buttons["Back to a circle"].tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 5), "back to the circle it was, there is still something to save")

        for _ in 0..<4 {
            undo.tap()
        }
        XCTAssertFalse(undo.isEnabled, "the four edits are not four steps back")
    }

    func testTheBrushAddsAndTheEraserTakesAway_OneStepEach() {
        let app = launch()
        let photo = app.otherElements.matching(NSPredicate(format: "label BEGINSWITH %@", "Panel photo with")).firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 60), "the editor did not open")
        app.buttons["Shape"].firstMatch.tap()
        let middle = photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        middle.tap()
        XCTAssertTrue(app.buttons["More for this outline"].waitForExistence(timeout: 5), "the hold was not picked")
        let undo = app.buttons["Undo"].firstMatch, below = middle.withOffset(CGVector(dx: 0, dy: 90))

        for tool in ["Brush", "Eraser"] {
            app.buttons[tool].firstMatch.tap()
            (tool == "Brush" ? middle : below).press(
                forDuration: 0.1, thenDragTo: tool == "Brush" ? below : middle, withVelocity: .slow, thenHoldForDuration: 0.3)
            XCTAssertTrue(undo.isEnabled, "\(tool) did nothing")
        }
        XCTAssertTrue(app.buttons["Save 1 change"].exists, "something else was changed as well")
        undo.tap()
        undo.tap()
        XCTAssertFalse(undo.isEnabled, "the two strokes are not two steps back")
        XCTAssertFalse(app.buttons["Save 1 change"].exists)
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "holds",
        ]
        app.launch()
        return app
    }
}

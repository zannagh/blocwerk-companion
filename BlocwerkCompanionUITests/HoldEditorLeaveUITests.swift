import XCTest

/// Unsaved hold edits are asked about when the full screen editor is left, by its close button and by the swipe back
/// from the edge; Cancel keeps the edits. The tab bar is away meanwhile.
@MainActor
final class HoldEditorLeaveUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testLeavingAsksAboutUnsavedHoldEdits() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "holds",
        ]
        app.launch()
        let add = app.buttons["Add"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["Activity"].exists, "the tab bar shows over the editor")

        add.tap()
        let photo = app.otherElements["Panel photo: tap where the new hold is"].firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 10))
        photo.tap()
        let save = app.buttons["Save 1 change"]
        XCTAssertTrue(save.waitForExistence(timeout: 5), "no hold was added")

        app.buttons["Close"].firstMatch.tap()
        keepEditing(app)
        XCTAssertTrue(save.waitForExistence(timeout: 5), "the edits were not kept")

        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5))
        edge.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
        keepEditing(app)
        XCTAssertTrue(save.waitForExistence(timeout: 5), "the edits were not kept")
    }

    /// The question shows; it is dismissed without an answer.
    private func keepEditing(_ app: XCUIApplication) {
        let question = app.staticTexts["Unsaved hold changes on this panel will be discarded. Leave anyway?"]
        XCTAssertTrue(question.waitForExistence(timeout: 5), "the question did not show")
        XCTAssertTrue(app.buttons["Discard & leave"].exists)
        // The dialog's cancel is a button or a tap outside it.
        let cancel = app.buttons["Cancel"].firstMatch
        if cancel.exists {
            cancel.tap()
        } else {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap()
        }
        XCTAssertTrue(question.waitForNonExistence(timeout: 5), "the question stayed")
    }
}

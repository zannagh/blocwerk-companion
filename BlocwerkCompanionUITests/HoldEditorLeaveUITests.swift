import XCTest

/// Unsaved hold edits are asked about when another tab goes back to the wall list: the Walls tab shows and the editor's
/// question is on screen; Cancel keeps the edits.
@MainActor
final class HoldEditorLeaveUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testBlocwerkOnAnotherTabAsksAboutUnsavedHoldEdits() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "holds",
        ]
        app.launch()
        XCTAssertTrue(app.staticTexts["Edit holds"].waitForExistence(timeout: 20))

        app.buttons["Add a hold"].tap()
        app.otherElements["Panel photo: tap where the new hold is"].firstMatch.tap()
        let save = app.buttons["Save 1 change"]
        XCTAssertTrue(save.waitForExistence(timeout: 5), "no hold was added")

        app.buttons["Activity"].firstMatch.tap()
        app.buttons["Blocwerk, go to My Walls"].firstMatch.tap()

        let question = app.staticTexts["Unsaved hold changes on this panel will be discarded. Leave anyway?"]
        XCTAssertTrue(question.waitForExistence(timeout: 5), "the question did not show")
        XCTAssertTrue(app.buttons["Discard & leave"].exists)
        // Dismissed without an answer (the dialog's cancel is a tap outside it): the edits stay.
        let cancel = app.buttons["Cancel"].firstMatch
        if cancel.exists {
            cancel.tap()
        } else {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap()
        }
        XCTAssertTrue(save.waitForExistence(timeout: 5), "the edits were not kept")
    }
}

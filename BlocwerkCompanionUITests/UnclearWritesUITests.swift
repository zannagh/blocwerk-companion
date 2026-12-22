import XCTest

/// "Are these yours?" on the wall list, with samples: both buttons, and the question before deleting. Keeps a picture of
/// each step.
@MainActor
final class UnclearWritesUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testDeleteAsksFirstAndThenTakesTheCardAway() {
        let app = launch()
        let title = app.staticTexts["Are these yours?"]
        XCTAssertTrue(title.waitForExistence(timeout: 60))
        app.buttons["Delete"].firstMatch.tap()
        let question = app.staticTexts["Delete these 3 changes?"]
        XCTAssertTrue(question.waitForExistence(timeout: 5), "the question did not show")
        keep("delete-question", of: app)
        dismiss(app)
        XCTAssertTrue(question.waitForNonExistence(timeout: 5))
        XCTAssertTrue(title.exists, "cancelled, the changes stay")

        app.buttons["Delete"].firstMatch.tap()
        XCTAssertTrue(question.waitForExistence(timeout: 5))
        let answers = app.buttons.matching(identifier: "Delete").allElementsBoundByIndex.filter(\.isHittable)
        answers.max { $0.frame.minY < $1.frame.minY }?.tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 5), "the card did not go")
        keep("deleted", of: app)
    }

    func testSendAsMineTakesTheCardAway() {
        let app = launch()
        let title = app.staticTexts["Are these yours?"]
        XCTAssertTrue(title.waitForExistence(timeout: 60))
        keep("card", of: app)
        app.buttons["Send as mine"].tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 5), "the card did not go")
        keep("sent", of: app)
    }

    /// The dialog's cancel is a button or a tap outside it; one in the status bar would not count.
    private func dismiss(_ app: XCUIApplication) {
        let cancel = app.buttons["Cancel"].firstMatch
        if cancel.exists {
            cancel.tap()
        } else {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.82)).tap()
        }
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
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwUnclearWrites", "YES",
        ]
        app.launch()
        return app
    }
}

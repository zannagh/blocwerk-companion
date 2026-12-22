import XCTest

/// Another account's panel photos: "Delete them and start" asks first and names the wall. Keeps a picture of each step.
@MainActor
final class PanelPhotosDeleteUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testItAsksFirstAndNamesTheWall() {
        for look in [XCUIDevice.Appearance.light, .dark] {
            XCUIDevice.shared.appearance = look
            let name = look == .light ? "light" : "dark"
            let app = launch()
            let start = app.buttons["Delete them and start"]
            XCTAssertTrue(start.waitForExistence(timeout: 60))
            keep("card-\(name)", of: app)
            start.tap()
            let question = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Delete the waiting photos of “")).firstMatch
            XCTAssertTrue(question.waitForExistence(timeout: 5), "the question did not show or does not name the wall")
            keep("question-\(name)", of: app)
            dismiss(app)
            XCTAssertTrue(question.waitForNonExistence(timeout: 5))
            XCTAssertTrue(start.exists, "cancelled, the photos stay")
        }
        XCUIDevice.shared.appearance = .light
    }

    /// The dialog's cancel is a button or a tap outside it; one in the status bar would not count.
    private func dismiss(_ app: XCUIApplication) {
        let cancel = app.buttons["Cancel"].firstMatch
        if cancel.exists {
            cancel.tap()
        } else {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.92)).tap()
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
            "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "panels", "-bwPanelSample", "others",
        ]
        app.launch()
        return app
    }
}

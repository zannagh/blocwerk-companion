import XCTest

/// "The wall was fully reset?" under the panel photos: closed at first, and only the wall's name lets it send. Sample
/// data, no server. Keeps a picture of each step.
@MainActor
final class PanelStartOverUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testTheWallsNameStartsItOver() {
        let app = launch("list")
        XCTAssertTrue(app.staticTexts["Prepare the update"].waitForExistence(timeout: 60))
        let line = app.staticTexts["The wall was fully reset?"].firstMatch
        let start = app.buttons["Send and start over"]
        scroll(app, to: line)
        XCTAssertFalse(start.exists, "it is open from the start")
        keep("closed", of: app)
        line.tap()
        scroll(app, to: start)
        XCTAssertFalse(start.isEnabled, "it can be sent without the wall's name")
        keep("open", of: app)
        let field = app.textFields.firstMatch
        let name = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Type '")).firstMatch.label
            .dropFirst("Type ".count).dropLast(" to confirm.".count)
        field.tap()
        field.typeText(String(name) + "\n")
        scroll(app, to: start)
        XCTAssertTrue(start.isEnabled, "the wall's name does not let it send")
        keep("named", of: app)
        keepDark("named", of: app)
        start.tap()
        let sent = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Sent '")).firstMatch
        XCTAssertTrue(sent.waitForExistence(timeout: 20), "it was not sent")
        XCTAssertTrue(start.waitForNonExistence(timeout: 5), "it stays open after it was sent")
        keep("sent", of: app)
    }

    func testAFailedStartOverStaysOneWhenSentAgain() {
        let app = launch("list", ["-bwPanelFailsFirst", "YES"])
        XCTAssertTrue(app.staticTexts["Prepare the update"].waitForExistence(timeout: 60))
        let line = app.staticTexts["The wall was fully reset?"].firstMatch
        let start = app.buttons["Send and start over"]
        scroll(app, to: line)
        line.tap()
        scroll(app, to: start)
        let field = app.textFields.firstMatch
        field.tap()
        field.typeText("Wide\n")
        scroll(app, to: start)
        start.tap()
        let failure = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'The instance could not be reached'")).firstMatch
        XCTAssertTrue(failure.waitForExistence(timeout: 10), "the failure is not said")
        scroll(app, to: start)
        keep("failed", of: app)
        XCTAssertEqual(field.value as? String, "Wide")
        XCTAssertTrue(start.isEnabled, "it cannot be repeated")
        start.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Sent '")).firstMatch.waitForExistence(timeout: 20))
        XCTAssertTrue(start.waitForNonExistence(timeout: 5), "it stays open after it was sent")
    }

    private func scroll(_ app: XCUIApplication, to element: XCUIElement) {
        for _ in 0..<12 {
            RunLoop.current.run(until: Date().addingTimeInterval(0.6))
            if element.exists, element.isHittable, element.frame.maxY < app.frame.maxY - 100 {
                return
            }
            app.swipeUp(velocity: .slow)
        }
        XCTFail("\(element) did not come into view")
    }

    /// The same page in dark, for its picture.
    private func keepDark(_ name: String, of app: XCUIApplication) {
        XCUIDevice.shared.appearance = .dark
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        keep(name + "-dark", of: app)
        XCUIDevice.shared.appearance = .light
    }

    private func keep(_ name: String, of app: XCUIApplication) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }

    private func launch(_ sample: String, _ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "panels", "-bwPanelSample", sample,
        ] + more
        app.launch()
        return app
    }
}

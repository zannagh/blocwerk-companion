import XCTest

/// The hold editor names the boulders that an edit touches: under a "Changed" mark, and before a hold is removed. Keeps a
/// picture of each step.
@MainActor
final class HoldBouldersUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAMarkAndARemovalNameTheBoulders() {
        lookAtBoth(launch(), "boulders")
    }

    func testAMarkAndARemovalInTheLargestText() {
        lookAtBoth(launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]), "boulders-largest")
    }

    private func lookAtBoth(_ app: XCUIApplication, _ name: String) {
        app.buttons["Layers and highlights"].firstMatch.tap()
        let usage = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Usage,")).firstMatch
        XCTAssertTrue(usage.waitForExistence(timeout: 10), "the sheet did not show")
        usage.tap()
        XCTAssertTrue(app.buttons["Next hold"].waitForExistence(timeout: 5), "the highlight did not show")
        markAHoldOfFewBoulders(in: app)
        keep("\(name)-changed", of: app)
        askFromTheCard(app, name)
    }

    /// The same two sentences without a card, for a hold that is tapped with a tool.
    func testTheToolsNameTheBoulders() {
        let app = launch()
        app.buttons["Layers and highlights"].firstMatch.tap()
        let usage = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Usage,")).firstMatch
        XCTAssertTrue(usage.waitForExistence(timeout: 10), "the sheet did not show")
        usage.tap()
        XCTAssertTrue(app.buttons["Next hold"].waitForExistence(timeout: 5), "the highlight did not show")
        app.buttons["Next hold"].tap()
        // The walk brings the hold to this place, and the photo stays there when a tool is taken.
        let hold = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.455))
        app.buttons["Mark"].firstMatch.tap()
        hold.tap()
        XCTAssertTrue(words("flagged for review when you save", in: app).waitForExistence(timeout: 5), "the tool does not say what it flags")
        keep("boulders-mark-tool", of: app)

        app.buttons["Add"].firstMatch.tap()
        app.buttons["Add"].firstMatch.tap()
        let remove = app.buttons["Remove"].firstMatch
        XCTAssertTrue(remove.waitForExistence(timeout: 5), "no Remove tool")
        remove.tap()
        hold.tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 5), "the tool does not ask")
        keep("boulders-remove-tool", of: app)
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForNonExistence(timeout: 5), "the question stays")
    }

    private func askFromTheCard(_ app: XCUIApplication, _ name: String) {
        let question = app.alerts.firstMatch
        reach("Remove", in: app).tap()
        XCTAssertTrue(question.waitForExistence(timeout: 5), "nothing is asked")
        XCTAssertTrue(words("historic when you save", in: app).label.contains(", "), "the question does not name the boulders")
        keep("\(name)-question", of: app)
        question.buttons["Cancel"].tap()
        XCTAssertTrue(question.waitForNonExistence(timeout: 5), "the question stays")
        XCTAssertTrue(app.buttons["Let go of this hold"].exists, "the hold went without a yes")

        reach("Remove", in: app).tap()
        XCTAssertTrue(question.waitForExistence(timeout: 5), "nothing is asked the second time")
        question.buttons["Remove"].tap()
        XCTAssertTrue(question.waitForNonExistence(timeout: 5), "the question stays after the yes")
        XCTAssertTrue(app.buttons["Let go of this hold"].waitForNonExistence(timeout: 5), "the hold is still there after the yes")
        keep("\(name)-removed", of: app)
    }

    /// Two to five boulders: above that only their number is said.
    private func markAHoldOfFewBoulders(in app: XCUIApplication) {
        let line = words("flagged for review when you save", in: app)
        for _ in 0..<20 {
            app.buttons["Next hold"].tap()
            reach("Changed", in: app).tap()
            XCTAssertTrue(line.waitForExistence(timeout: 5), "the mark does not say what it flags")
            if line.label.contains(", ") {
                return
            }
            reach("Changed", in: app).tap()
        }
        XCTFail("no hold with few boulders")
    }

    /// The card scrolls when the text is large.
    private func reach(_ label: String, in app: XCUIApplication) -> XCUIElement {
        let button = app.buttons[label].firstMatch
        for _ in 0..<6 where !(button.exists && button.isHittable) {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
            start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)))
        }
        return button
    }

    private func words(_ part: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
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
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES", "-bwHoldChanges", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "holds",
        ] + more
        app.launch()
        XCTAssertTrue(app.buttons["Layers and highlights"].firstMatch.waitForExistence(timeout: 60), "the editor did not show")
        return app
    }
}

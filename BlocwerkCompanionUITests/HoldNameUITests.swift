import XCTest

/// The hold editor's Name tool from hold to hold, and a new hold placed with the magnifier. Keeps a picture of each step.
@MainActor
final class HoldNameUITests: XCTestCase {
    /// Two holds without a name, high enough to stay in sight above the keyboard.
    private let first = CGVector(dx: 0.622, dy: 0.364)
    private let second = CGVector(dx: 0.918, dy: 0.254)

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testHoldsAreNamedOneAfterAnotherAndThatIsUndone() {
        let app = launch()
        // Select is picked already: tapped again it shows its relatives.
        app.buttons["Select"].firstMatch.tap()
        let tool = app.buttons["Name"].firstMatch
        XCTAssertTrue(tool.waitForExistence(timeout: 5), "Select has no relative")
        tool.tap()
        XCTAssertTrue(app.staticTexts["Tap a hold to name it."].waitForExistence(timeout: 5), "the tool says nothing")
        keep("name-start", of: app)
        app.coordinate(withNormalizedOffset: first).tap()
        let field = app.textFields["Name"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "there is no field")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "the keyboard did not come")
        field.typeText("Arete")
        XCTAssertTrue(app.buttons["Save 1 change"].waitForExistence(timeout: 5), "the name is no change")
        app.coordinate(withNormalizedOffset: second).tap()
        XCTAssertTrue(app.keyboards.firstMatch.exists, "the keyboard went")
        field.typeText("Dyno")
        XCTAssertTrue(app.buttons["Save 2 changes"].waitForExistence(timeout: 5), "the second hold has no name")
        XCTAssertEqual(field.value as? String, "Dyno", "the first hold's name came along")
        keep("name-keyboard", of: app)
        app.buttons["Undo"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Save 1 change"].waitForExistence(timeout: 5), "the two names are not two steps")
        keep("name-undone", of: app)
    }

    func testAHoldPickedBeforeKeepsItsPickAndGetsTheKeyboard() {
        let app = launch()
        app.coordinate(withNormalizedOffset: first).tap()
        XCTAssertTrue(app.buttons["Let go of this hold"].waitForExistence(timeout: 5), "no hold is picked")
        app.buttons["Select"].firstMatch.tap()
        let tool = app.buttons["Name"].firstMatch
        XCTAssertTrue(tool.waitForExistence(timeout: 5), "Select has no relative")
        tool.tap()
        XCTAssertTrue(app.textFields["Name"].firstMatch.waitForExistence(timeout: 5), "the hold is not picked any more")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "the keyboard did not come")
        app.textFields["Name"].firstMatch.typeText("Arete")
        XCTAssertTrue(app.buttons["Save 1 change"].waitForExistence(timeout: 5), "the name is no change")
    }

    func testARestingFingerAddsTheHoldWhereItLifts() {
        let app = launch()
        app.buttons["Add"].firstMatch.tap()
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.42, dy: 0.42))
        start.press(
            forDuration: 0.6, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.47, dy: 0.42)),
            withVelocity: .slow, thenHoldForDuration: 1.5)
        XCTAssertTrue(app.buttons["Save 1 change"].waitForExistence(timeout: 5), "no hold was added")
        keep("name-loupe-added", of: app)
    }

    func testTheMenuGoesToTheLinksAndBack() {
        let app = launch()
        app.buttons["More actions"].firstMatch.tap()
        let link = app.buttons["Link holds across panels"].firstMatch
        XCTAssertTrue(link.waitForExistence(timeout: 5), "the menu has no links")
        keep("name-menu", of: app)
        link.tap()
        XCTAssertTrue(app.buttons["Layers and highlights"].firstMatch.waitForNonExistence(timeout: 10), "the links did not open")
        keep("name-links", of: app)
        // The page has no button for it: back is the swipe from the edge.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
        XCTAssertTrue(app.buttons["Layers and highlights"].firstMatch.waitForExistence(timeout: 10), "Back does not lead to the editor")
        keep("name-back", of: app)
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

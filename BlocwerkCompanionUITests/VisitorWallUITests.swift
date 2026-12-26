import XCTest

/// A boulder of a public wall and of the demo wall for somebody signed out: the buttons and the pill that asks for an
/// account.
@MainActor
final class VisitorWallUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    /// The demo is in the tab itself, so the pill has to keep clear of the bar.
    func testThePillOnTheDemoWall() {
        XCUIDevice.shared.appearance = .dark
        let app = launch([])
        open("Wide", in: app)
        let pill = tapSend(in: app)
        XCTAssertEqual(pill.label, "Create an account or sign in to log this climb.")
        let signIn = app.buttons["visitor-pill-sign-in"]
        XCTAssertLessThan(signIn.frame.maxY, app.buttons["Browse"].firstMatch.frame.minY, "the pill covers the bar")
        keep(app, "visitor-pill-demo-dark")
        XCTAssertTrue(pill.waitForNonExistence(timeout: 12), "the pill does not go by itself")
    }

    func testThePillOnAPublicWall() {
        let app = launch(["-bwTabSamples", "public"])
        open("Cellar Board", in: app)
        let pill = tapSend(in: app)
        XCTAssertEqual(
            pill.label, "Create an account or sign in to log this climb. The wall's admins then let you in.")
        keep(app, "visitor-pill-wall")
        app.buttons["visitor-pill-create"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForNonExistence(timeout: 5), "the sheet is still up")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Sign in to '")).firstMatch
            .waitForExistence(timeout: 5), "the sign-in is not shown")
    }

    private func launch(_ more: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedOut",
            "-bwDemoStub", "YES", "-bwWallPage", "boulders",
        ] + more
        app.launch()
        return app
    }

    /// The wall from the list, then its first boulder.
    private func open(_ wall: String, in app: XCUIApplication) {
        let card = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", wall)).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 20), "no wall")
        reach(card, in: app)
        card.tap()
        let all = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'All boulders'")).firstMatch
        if all.waitForExistence(timeout: 5) {
            all.tap()
        }
        let boulder = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Pinky To(e) Pinky'")).firstMatch
        XCTAssertTrue(boulder.waitForExistence(timeout: 10), "no boulder")
        reach(boulder, in: app)
        boulder.tap()
    }

    private func tapSend(in app: XCUIApplication) -> XCUIElement {
        let send = app.buttons["Send"]
        XCTAssertTrue(send.waitForExistence(timeout: 10), "no buttons for the visitor")
        reach(send, in: app)
        send.tap()
        let pill = app.staticTexts["visitor-pill"]
        XCTAssertTrue(pill.waitForExistence(timeout: 5), "no pill")
        return pill
    }

    private func reach(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<8 where !element.isHittable {
            app.swipeUp(velocity: .slow)
        }
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

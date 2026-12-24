import XCTest

/// "Start session" on the Activity tab (`-bwTabSamples gyms`): the walls and the gyms climbed in.
@MainActor
final class StartSessionUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.appearance = .light
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testTheSheetOffersWallsAndGymsAndLeadsToAllGyms() {
        let app = launch("gyms")
        openSheet(in: app)
        XCTAssertTrue(app.buttons["Home Wall"].exists)
        XCTAssertTrue(gym("Blockhaus", in: app).exists)
        XCTAssertFalse(app.buttons["Log by grade"].exists, "for somebody on no wall only")
        keep(app, "start-sheet")
        app.buttons["All gyms"].tap()
        XCTAssertTrue(app.textFields["Search by name"].waitForExistence(timeout: 10), "the gyms are not shown")
        keep(app, "start-all-gyms")
    }

    func testChoosingAGymClosesTheSheet() {
        let app = launch("gyms")
        openSheet(in: app)
        gym("Boulder Gym", in: app).tap()
        XCTAssertTrue(title(in: app).waitForNonExistence(timeout: 5))
        keep(app, "start-picked")
    }

    func testAFailedStartInAGymIsSaid() {
        let app = launch("gyms,failing")
        openSheet(in: app)
        gym("Boulder Gym", in: app).tap()
        let said = app.staticTexts["Could not start the session. Check your connection and try again."]
        XCTAssertTrue(said.waitForExistence(timeout: 5))
        // At once: the message goes by itself.
        keep(app, "start-failed", after: 0)
    }

    func testTheSheetWithTheLargestText() {
        let app = launch("gyms", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        openSheet(in: app)
        keep(app, "start-sheet-largest")
        let cancel = app.buttons["Cancel"]
        for step in 1...8 where !cancel.isHittable {
            app.swipeUp(velocity: .slow)
            keep(app, "start-sheet-largest-\(step)")
        }
        XCTAssertTrue(cancel.isHittable)
    }

    func testTheSheetInTheDark() {
        XCUIDevice.shared.appearance = .dark
        let app = launch("gyms")
        openSheet(in: app)
        keep(app, "start-sheet-dark")
    }

    private func launch(_ samples: String, _ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "activity",
            "-bwActivityFixtures", "YES", "-bwWallFixtures", "YES", "-bwTabSamples", samples,
        ] + more
        app.launch()
        return app
    }

    private func title(in app: XCUIApplication) -> XCUIElement {
        app.staticTexts["Where are you climbing?"]
    }

    private func gym(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func openSheet(in app: XCUIApplication) {
        let add = app.buttons["Add training or session"]
        XCTAssertTrue(add.waitForExistence(timeout: 20))
        add.tap()
        let start = app.buttons["Start session"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        XCTAssertTrue(title(in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(gym("Boulder Gym", in: app).waitForExistence(timeout: 5))
    }

    private func keep(_ app: XCUIApplication, _ name: String, after wait: TimeInterval = 0.6) {
        RunLoop.current.run(until: Date().addingTimeInterval(wait))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

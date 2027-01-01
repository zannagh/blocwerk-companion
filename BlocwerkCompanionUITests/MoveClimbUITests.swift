import XCTest

/// "Change" on the reader's own logs of a gym boulder and of a gym's climbs by grade: the small sheet, the pill with Undo,
/// light, dark and at the largest text. Sample data (`-bwTabSamples gyms`), no server.
@MainActor
final class MoveClimbUITests: XCTestCase {
    private let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.appearance = .light
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testASendIsMovedAndMovedBack() {
        walk(openBoulder(), "move-light")
    }

    func testTheSheetInTheDarkTheme() {
        XCUIDevice.shared.appearance = .dark
        walk(openBoulder(), "move-dark")
    }

    func testTheSheetWithTheLargestText() {
        walk(openBoulder(largest), "move-largest")
    }

    func testClimbsByGradeHaveChangeToo() {
        let app = launch()
        openGym(in: app)
        app.turnGym(to: "Info")
        let change = app.buttons["Change the day of the 6B climb"]
        for _ in 0..<14 where !change.isHittable {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(change.isHittable)
        XCTAssertGreaterThanOrEqual(change.frame.height.rounded(), 44)
        keep(app, "move-grade-list")
        change.tap()
        XCTAssertTrue(app.staticTexts["When was this send?"].waitForExistence(timeout: 5))
        app.buttons["Move"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Moved to '")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Undo"].exists)
    }

    private func walk(_ app: XCUIApplication, _ name: String) {
        let send = app.buttons["Change the day of this send"]
        for _ in 0..<14 where !send.isHittable {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(send.isHittable)
        XCTAssertTrue(app.buttons["Change the day of this attempt"].exists)
        XCTAssertGreaterThanOrEqual(send.frame.height.rounded(), 44)
        keep(app, "\(name)-list")
        send.tap()
        XCTAssertTrue(app.staticTexts["When was this send?"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Cancel"].exists)
        keep(app, "\(name)-sheet")
        app.buttons["Move"].tap()
        let moved = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Moved to '")).firstMatch
        XCTAssertTrue(moved.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["When was this send?"].waitForNonExistence(timeout: 5), "the sheet stayed")
        keep(app, "\(name)-moved")
        app.buttons["Undo"].tap()
        XCTAssertTrue(app.staticTexts["Moved back."].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Undo"].exists)
        keep(app, "\(name)-back")
    }

    private func openBoulder(_ more: [String] = []) -> XCUIApplication {
        let app = launch(more)
        openGym(in: app)
        let section = row("Slab left of the entrance", in: app)
        scroll(to: section, in: app, tries: 14)
        section.tap()
        XCTAssertTrue(app.staticTexts["6 boulders"].waitForExistence(timeout: 5))
        let yellow = row("Yellow", in: app)
        scroll(to: yellow, in: app, tries: 14)
        yellow.tap()
        XCTAssertTrue(app.buttons["More for this boulder"].waitForExistence(timeout: 5))
        return app
    }

    private func launch(_ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "walls",
            "-bwWallFixtures", "YES", "-bwTabSamples", "gyms",
        ] + more
        app.launch()
        return app
    }

    private func openGym(in app: XCUIApplication) {
        XCTAssertTrue(app.buttons["Gyms"].waitForExistence(timeout: 20))
        app.buttons["Gyms"].tap()
        let gym = row("Boulder Gym", in: app)
        XCTAssertTrue(gym.waitForExistence(timeout: 5))
        scroll(to: gym, in: app)
        gym.tap()
        XCTAssertTrue(app.buttons["Not in a section? Log by grade"].waitForExistence(timeout: 10))
    }

    private func row(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func scroll(to element: XCUIElement, in app: XCUIApplication, tries: Int = 6) {
        for _ in 0..<tries where !element.isHittable {
            app.swipeUp(velocity: .slow)
        }
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

import XCTest

/// "Tick climbs" on an activity with a length and nothing ticked (`-bwActivityFixtures YES`, `-bwTabSamples gyms`): its page,
/// the Where step with the times of the activity, then the Logging tab.
@MainActor
final class TickClimbsUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testTheButtonOpensTheWhereStepAndTheGymOpensTheLoggingTab() {
        let app = openActivity([])
        keep(app, "activity-page")
        app.buttons["Tick climbs"].tap()
        XCTAssertTrue(app.staticTexts["Where did you climb?"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Next"].exists, "the times are known")
        XCTAssertFalse(app.buttons["Back"].exists)
        keep(app, "where-step")
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Tick the boulders'")).firstMatch.tap()
        let gym = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Boulder Gym'")).firstMatch
        XCTAssertTrue(gym.waitForExistence(timeout: 10))
        gym.tap()
        XCTAssertTrue(app.buttons["Logging"].firstMatch.waitForExistence(timeout: 10), "the Logging tab did not appear")
        keep(app, "logging-tab")
    }

    func testDarkAndLargestText() {
        XCUIDevice.shared.appearance = .dark
        let large = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        let app = openActivity(large)
        let button = app.buttons["Tick climbs"]
        for _ in 0..<4 where !button.isHittable {
            app.swipeUp()
        }
        keep(app, "activity-page-dark-largest")
        button.tap()
        XCTAssertTrue(app.staticTexts["Where did you climb?"].waitForExistence(timeout: 5))
        keep(app, "where-step-dark-largest")
    }

    private func openActivity(_ more: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "activity",
            "-bwActivityFixtures", "YES", "-bwActivityPage", "list", "-bwTabSamples", "gyms",
        ] + more
        app.launch()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'no items'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 20))
        for _ in 0..<4 where !row.isHittable {
            app.swipeUp()
        }
        row.tap()
        XCTAssertTrue(app.buttons["Tick climbs"].waitForExistence(timeout: 10) || app.swipeUpThenExists("Tick climbs"))
        return app
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

private extension XCUIApplication {
    func swipeUpThenExists(_ button: String) -> Bool {
        for _ in 0..<4 where !buttons[button].exists {
            swipeUp()
        }
        return buttons[button].exists
    }
}

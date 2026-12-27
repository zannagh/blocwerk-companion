import XCTest

/// A past session opened for logging: the red dot tab, its page, grades added into it, and "Finish logging"
/// (`-bwActivityFixtures YES`, `-bwTabSamples gyms`; `logging` has one open from the start).
@MainActor
final class PastLoggingUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testAnOpenedSessionHasATabAndIsFinishedFromIt() {
        let app = launch("gyms")
        openAGym(in: app)
        let tab = app.buttons["Logging"].firstMatch
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "the red dot tab did not appear")
        keep(app, "logging-tab")
        tab.tap()
        XCTAssertTrue(app.buttons["Tick boulders at Boulder Gym"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["WHAT YOU TICKED"].exists)
        XCTAssertFalse(app.buttons["Change day or length"].exists, "that is a later change")
        let finish = app.buttons["Finish logging"]
        XCTAssertTrue(finish.isHittable, "Finish logging is below the edge")
        keep(app, "logging-page")
        app.buttons["Add by grade"].tap()
        let grade = app.buttons["6B"]
        XCTAssertTrue(grade.waitForExistence(timeout: 5), "the grade pad did not open")
        grade.tap()
        let send = app.buttons.matching(NSPredicate(format: "label == 'Send' AND enabled == true")).firstMatch
        for _ in 0..<3 where !send.isHittable {
            app.swipeUp(velocity: .slow)
        }
        send.tap()
        XCTAssertTrue(app.staticTexts["Logged 6B · Send"].waitForExistence(timeout: 5))
        keep(app, "logging-grade")
        let done = app.buttons["Done"]
        for _ in 0..<3 where !done.isHittable {
            app.swipeUp()
        }
        done.tap()
        XCTAssertTrue(finish.waitForExistence(timeout: 5) && finish.isHittable)
        finish.tap()
        XCTAssertTrue(tab.waitForNonExistence(timeout: 10), "the red dot tab stayed")
        XCTAssertTrue(app.buttons["Add training or session"].waitForExistence(timeout: 10), "Activity does not show")
    }

    func testThePageInDarkAndWithTheLargestText() {
        XCUIDevice.shared.appearance = .dark
        let large = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        let app = launch("gyms,logging", large)
        let tab = app.buttons["Logging"].firstMatch
        XCTAssertTrue(tab.waitForExistence(timeout: 20))
        tab.tap()
        XCTAssertTrue(app.staticTexts["WHAT YOU TICKED"].waitForExistence(timeout: 5))
        keep(app, "logging-page-dark-largest")
        let finish = app.buttons["Finish logging"]
        for _ in 0..<4 where !finish.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(finish.isHittable)
    }

    private func launch(_ samples: String, _ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "activity",
            "-bwActivityFixtures", "YES", "-bwTabSamples", samples,
        ] + more
        app.launch()
        return app
    }

    /// Activity > "+" > Log a past session > Next > a gym.
    private func openAGym(in app: XCUIApplication) {
        let add = app.buttons["Add training or session"]
        XCTAssertTrue(add.waitForExistence(timeout: 20))
        add.tap()
        app.buttons["Log by grade"].tap()
        let past = app.buttons["Log a past session"]
        XCTAssertTrue(past.waitForExistence(timeout: 5))
        past.tap()
        app.buttons["Next"].tap()
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Tick the boulders")).firstMatch.tap()
        let gym = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Boulder Gym")).firstMatch
        XCTAssertTrue(gym.waitForExistence(timeout: 10))
        gym.tap()
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

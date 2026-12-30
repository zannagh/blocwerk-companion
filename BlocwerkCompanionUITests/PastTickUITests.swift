import XCTest

/// While a past session is open for logging (`-bwTabSamples logging`, in the sample gym, three days ago): the line above a
/// boulder's buttons, the gym as it was that day, and a live start that is asked about.
@MainActor
final class PastTickUITests: XCTestCase {
    private static let gym = "https://blocwerk.invalid/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testABoulderOfTheSessionsGymHasTheRedLineAndTicksIntoIt() {
        let app = launch("gyms,logging", tab: "walls", ["-bwWallFixtures", "YES"])
        let gyms = app.buttons["Gyms"]
        XCTAssertTrue(gyms.waitForExistence(timeout: 20))
        gyms.tap()
        let gym = row("Boulder Gym", in: app)
        XCTAssertTrue(gym.waitForExistence(timeout: 5))
        gym.tap()
        let section = row("Slab left of the entrance", in: app)
        XCTAssertTrue(section.waitForExistence(timeout: 10))
        for _ in 0..<14 where !section.isHittable {
            app.swipeUp(velocity: .slow)
        }
        section.tap()
        let yellow = row("Yellow", in: app)
        for _ in 0..<14 where !yellow.isHittable {
            app.swipeUp(velocity: .slow)
        }
        yellow.tap()
        let line = app.descendants(matching: .any)["past-tick-line"]
        XCTAssertTrue(line.waitForExistence(timeout: 10), "the red line is missing")
        XCTAssertTrue(line.label.hasPrefix("Ticks go to "), line.label)
        for _ in 0..<4 where !app.buttons["Send"].isHittable {
            app.swipeUp(velocity: .slow)
        }
        keep(app, "tick-red-line")
        app.buttons["Send"].tap()
        XCTAssertTrue(app.staticTexts["Send logged"].waitForExistence(timeout: 5))
    }

    func testABoulderElsewhereCountsForToday() {
        let app = launch(
            "logging", tab: "walls",
            ["-bwWallFixtures", "YES", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a",
             "-bwOpenBoulder", "7ec12dff-470d-4173-a9fd-e5addb1db58c"])
        let today = app.staticTexts["past-tick-today"]
        XCTAssertTrue(today.waitForExistence(timeout: 20), "the line for today is missing")
        XCTAssertTrue(today.label.hasPrefix("Counts for today, not for "), today.label)
        XCTAssertFalse(app.descendants(matching: .any)["past-tick-line"].exists)
        for _ in 0..<3 where !app.buttons["Attempt"].isHittable {
            app.swipeUp(velocity: .slow)
        }
        keep(app, "tick-counts-for-today")
    }

    func testTheGymPageIsAsItWasOnThatDay() {
        let app = launch("gyms,map,logging", tab: "walls", ["-bwWallFixtures", "YES", "-bwOpenLink", Self.gym])
        let notice = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Showing the gym as it was on '")).firstMatch
        XCTAssertTrue(notice.waitForExistence(timeout: 20), "the page does not say which day it shows")
        keep(app, "gym-on-that-day")
        app.turnGym(to: "Sections")
        XCTAssertTrue(notice.waitForExistence(timeout: 5))
        keep(app, "gym-on-that-day-list")
    }

    func testTheGymAsItWasInDarkAndWithTheLargestText() {
        XCUIDevice.shared.appearance = .dark
        let large = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        let app = launch("gyms,map,logging", tab: "walls", ["-bwWallFixtures", "YES", "-bwOpenLink", Self.gym] + large)
        let notice = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Showing the gym as it was on '")).firstMatch
        XCTAssertTrue(notice.waitForExistence(timeout: 20), "the page does not say which day it shows")
        keep(app, "gym-on-that-day-dark-largest")
        app.turnGym(to: "Sections")
        XCTAssertTrue(notice.waitForExistence(timeout: 5))
        keep(app, "gym-on-that-day-list-dark-largest")
    }

    /// A wall's start: the page asks, and "Keep logging" starts nothing.
    func testAWallStartOnTheActivityTabAsksInsteadOfAToast() {
        let app = launch("logging", tab: "activity", ["-bwActivityFixtures", "YES"])
        app.buttons["Add training or session"].tap()
        app.buttons["Start session"].tap()
        let wall = app.buttons["Home Wall"]
        XCTAssertTrue(wall.waitForExistence(timeout: 10))
        wall.tap()
        XCTAssertTrue(app.staticTexts["Start a session now?"].waitForExistence(timeout: 10), "no question")
        XCTAssertFalse(app.staticTexts["You are still logging a past session. Finish that first."].exists, "a toast was shown")
        keep(app, "activity-start-now")
        app.buttons["Keep logging"].tap()
        XCTAssertTrue(app.staticTexts["Start a session now?"].waitForNonExistence(timeout: 5))
    }

    func testAGradeStartOnTheActivityTabAsksAndFinishStartsIt() {
        let app = launch("logging", tab: "activity", ["-bwActivityFixtures", "YES"])
        app.buttons["Add training or session"].tap()
        app.buttons["Log by grade"].tap()
        let now = app.buttons["Climbing now"]
        XCTAssertTrue(now.waitForExistence(timeout: 10))
        now.tap()
        XCTAssertTrue(app.staticTexts["Start a session now?"].waitForExistence(timeout: 10), "no question")
        let finish = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Finish ' AND label ENDSWITH ' and start now'")).firstMatch
        finish.tap()
        XCTAssertTrue(app.staticTexts["Start a session now?"].waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Logging"].waitForNonExistence(timeout: 10), "the red dot stayed")
    }

    private func launch(_ samples: String, tab: String, _ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", tab,
            "-bwTabSamples", samples,
        ] + more
        app.launch()
        return app
    }

    private func row(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

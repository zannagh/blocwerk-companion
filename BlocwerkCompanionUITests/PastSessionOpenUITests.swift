import XCTest

/// "Log a past session" from the Activity tab: the times, where one climbed, then the gym or the home wall
/// (`-bwActivityFixtures YES`, `-bwTabSamples gyms`; `walls` adds a second wall, `older` is an instance without the routes).
@MainActor
final class PastSessionOpenUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testTheQuestionOffersGymHomeAndGradesOnly() {
        let app = openTimes([])
        keep(app, "step-1-times")
        app.buttons["Next"].tap()
        XCTAssertTrue(app.staticTexts["Where did you climb?"].waitForExistence(timeout: 5))
        for detail in ["Tick the boulders", "A home wall", "Just count grades"] {
            XCTAssertTrue(choice(detail, in: app).exists, "\(detail) is missing")
        }
        XCTAssertTrue(app.staticTexts["Tick the boulders that hung that day."].exists)
        XCTAssertTrue(app.staticTexts["A home wall: tick its boulders."].exists)
        XCTAssertTrue(app.staticTexts["Just count grades, no boulders."].exists)
        keep(app, "step-2-place")
        app.buttons["Back"].tap()
        XCTAssertTrue(app.buttons["Next"].waitForExistence(timeout: 5), "Back leads to the times")
    }

    func testAGymIsPickedAndTheSessionOpens() {
        let app = openTimes([])
        app.buttons["Next"].tap()
        choice("Tick the boulders", in: app).tap()
        let search = app.textFields["Search gyms"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        let gym = button(startingWith: "Boulder Gym", in: app)
        XCTAssertTrue(gym.waitForExistence(timeout: 10))
        keep(app, "step-3-gym")
        gym.tap()
        assertClosed(app)
    }

    func testTwoWallsAreAsked() {
        let app = openTimes(["-bwTabSamples", "gyms,walls"])
        app.buttons["Next"].tap()
        choice("A home wall", in: app).tap()
        XCTAssertTrue(app.staticTexts["Which wall?"].waitForExistence(timeout: 10))
        XCTAssertTrue(button(startingWith: "Home Wall", in: app).exists)
        XCTAssertTrue(button(startingWith: "Lena's spray wall", in: app).exists)
        keep(app, "step-3-wall")
        button(startingWith: "Lena's", in: app).tap()
        assertClosed(app)
    }

    func testOneWallOpensAtOnce() {
        let app = openTimes([])
        app.buttons["Next"].tap()
        choice("A home wall", in: app).tap()
        assertClosed(app)
    }

    func testGradesOnlyIsTodaysGradePad() {
        let app = openTimes([])
        app.buttons["Next"].tap()
        choice("Just count grades", in: app).tap()
        XCTAssertTrue(app.buttons["6B"].waitForExistence(timeout: 10), "the grade pad")
    }

    func testAnOlderInstanceFallsBackToTodaysForm() {
        let app = openTimes(["-bwTabSamples", "gyms,older"])
        app.buttons["Next"].tap()
        choice("Tick the boulders", in: app).tap()
        let gym = button(startingWith: "Boulder Gym", in: app)
        XCTAssertTrue(gym.waitForExistence(timeout: 10))
        gym.tap()
        XCTAssertTrue(app.buttons["Next: add climbs"].waitForExistence(timeout: 10), "today's form with its boulders")
        keep(app, "older-instance-form")
    }

    func testTheStepsInDarkAndWithTheLargestText() {
        XCUIDevice.shared.appearance = .dark
        let large = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        let app = openTimes(large)
        keep(app, "step-1-dark-largest")
        let next = app.buttons["Next"]
        for _ in 0..<4 where !next.isHittable {
            app.swipeUp()
        }
        next.tap()
        XCTAssertTrue(app.staticTexts["Where did you climb?"].waitForExistence(timeout: 5))
        keep(app, "step-2-dark-largest")
        let grades = choice("Just count grades", in: app)
        for _ in 0..<4 where !grades.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(grades.isHittable, "the last choice cannot be reached")
        keep(app, "step-2-dark-largest-end")
    }

    private func openTimes(_ more: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        let samples = more.contains("-bwTabSamples") ? [] : ["-bwTabSamples", "gyms"]
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "activity",
            "-bwActivityFixtures", "YES",
        ] + samples + more
        app.launch()
        let add = app.buttons["Add training or session"]
        XCTAssertTrue(add.waitForExistence(timeout: 20))
        add.tap()
        app.buttons["Log by grade"].tap()
        let past = app.buttons["Log a past session"]
        XCTAssertTrue(past.waitForExistence(timeout: 5))
        past.tap()
        XCTAssertTrue(app.buttons["Next"].waitForExistence(timeout: 5))
        return app
    }

    /// The page behind a sheet is still in the tree: the sheet is closed when its title is gone.
    private func assertClosed(_ app: XCUIApplication) {
        let title = app.staticTexts["Past session"]
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: title)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 10), .completed, "the sheet did not close")
    }

    /// A choice, gym or wall row by its second line: the tab bar has a "Home" of its own.
    private func choice(_ detail: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", detail)).firstMatch
    }

    private func button(startingWith label: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

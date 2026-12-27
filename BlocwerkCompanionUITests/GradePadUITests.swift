import XCTest

/// The grade pad on the session page (`-bwTabSamples session,grades`) and "Log by grade" in Activity's menu.
@MainActor
final class GradePadUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAGradeIsLoggedAndTakenBack() {
        let app = launch(["-bwTabSamples", "session,grades"])
        openSession(in: app)
        XCTAssertFalse(app.buttons["Send"].isEnabled, "Send works before a grade is picked")
        keep(app, "pad")
        let grade = app.buttons["6B"].frame
        let hadButtons = isInView(app.buttons["Send"], of: app)
        app.buttons["6B"].tap()
        XCTAssertTrue(app.staticTexts["How did it go?"].waitForExistence(timeout: 5))
        XCTAssertTrue(isInView(app.buttons["Send"], of: app), "the buttons stand below the edge")
        if hadButtons {
            XCTAssertEqual(app.buttons["6B"].frame, grade, "the grades moved when one was picked")
        }
        keep(app, "pad-picked")
        tapSend(in: app)
        XCTAssertTrue(app.staticTexts["Logged 6B · Send"].waitForExistence(timeout: 5))
        XCTAssertTrue(isInView(app.buttons["Undo Logged 6B · Send"], of: app), "Undo stands below the edge")
        keep(app, "pad-logged")
        app.buttons["Undo Logged 6B · Send"].tap()
        XCTAssertTrue(app.staticTexts["Logged 6B · Send"].waitForNonExistence(timeout: 5))
    }

    private static let kept = "Kept on this iPhone: 6B · Send. It is sent when there is a connection."

    /// `failing`: the instance cannot be reached.
    func testAClimbWithoutSignalIsKeptAndTakenBack() {
        let app = launch(["-bwTabSamples", "session,grades,failing"])
        openSession(in: app)
        app.buttons["6B"].tap()
        tapSend(in: app)
        let said = app.staticTexts[Self.kept]
        XCTAssertTrue(said.waitForExistence(timeout: 5))
        XCTAssertTrue(isInView(said, of: app), "the words stand below the edge")
        XCTAssertFalse(app.buttons["6B"].isSelected || app.buttons["Send"].isEnabled, "the pad did not let go")
        keep(app, "pad-kept")
        XCUIDevice.shared.appearance = .dark
        defer { XCUIDevice.shared.appearance = .light }
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        keep(app, "pad-kept-dark")
        app.buttons["Undo 6B · Send"].tap()
        XCTAssertTrue(said.waitForNonExistence(timeout: 5))
    }

    func testTheVScale() {
        let app = launch(["-bwTabSamples", "session,grades", "-gradeScale.fixture", "v"])
        openSession(in: app)
        XCTAssertTrue(app.buttons["V5"].exists)
        XCTAssertTrue(app.staticTexts["V4-"].exists, "the climbs of today stay in Font")
        keep(app, "pad-v")
    }

    func testLogByGradeSaysWhichSessionItEnds() {
        let app = launch(["-bwInitialTab", "activity", "-bwActivityFixtures", "YES", "-bwActivitySession", "YES"])
        let add = app.buttons["Add training or session"]
        XCTAssertTrue(add.waitForExistence(timeout: 20))
        add.tap()
        let entry = app.buttons["Log by grade"]
        XCTAssertTrue(entry.waitForExistence(timeout: 5))
        keep(app, "menu")
        entry.tap()
        XCTAssertTrue(app.staticTexts["You're in a session at Home Wall."].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["End it and start here"].exists)
        keep(app, "sheet")
    }

    /// Also at the largest text size: nothing cut, nothing below the edge.
    func testAKeptClimbIsSaidInFullWithTheLargestText() {
        let app = launch([
            "-bwTabSamples", "session,grades,failing",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ])
        openSession(in: app)
        for _ in 0..<8 where !app.buttons["6B"].isHittable {
            app.swipeUp(velocity: .slow)
        }
        app.buttons["6B"].tap()
        tapSend(in: app)
        XCTAssertTrue(app.staticTexts[Self.kept].waitForExistence(timeout: 5))
        keep(app, "pad-kept-largest")
        let undo = app.buttons["Undo 6B · Send"]
        for _ in 0..<5 where !undo.isHittable {
            app.swipeUp(velocity: .slow)
        }
        keep(app, "pad-kept-largest-undo")
        XCTAssertTrue(undo.isHittable)
    }

    func testTheSheetWithTheLargestText() {
        let app = launch([
            "-bwInitialTab", "activity", "-bwActivityFixtures", "YES", "-bwActivitySession", "YES",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ])
        let add = app.buttons["Add training or session"]
        XCTAssertTrue(add.waitForExistence(timeout: 20))
        add.tap()
        let entry = app.buttons["Log by grade"]
        XCTAssertTrue(entry.waitForExistence(timeout: 5))
        for _ in 0..<3 where !entry.isHittable {
            app.swipeUp()
        }
        entry.tap()
        let start = app.buttons["End it and start here"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        for _ in 0..<3 where !app.buttons["Cancel"].isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(app.buttons["Cancel"].isHittable)
        keep(app, "sheet-largest")
    }

    /// The bar on a boulder's page, for its picture.
    func testTheBarOnABouldersPage() {
        let app = launch([
            "-bwInitialTab", "walls", "-bwWallFixtures", "YES",
            "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenBoulder", "7ec12dff-470d-4173-a9fd-e5addb1db58c",
        ])
        XCTAssertTrue(app.buttons["Attempt"].waitForExistence(timeout: 20))
        for _ in 0..<3 where !isInView(app.buttons["Attempt"], of: app) {
            app.swipeUp(velocity: .slow)
        }
        keep(app, "boulder")
    }

    func testAPastSessionTakesItsClimbsAndOpensItsActivity() {
        let app = launch(["-bwInitialTab", "activity", "-bwActivityFixtures", "YES"])
        let add = app.buttons["Add training or session"]
        XCTAssertTrue(add.waitForExistence(timeout: 20))
        add.tap()
        app.buttons["Log by grade"].tap()
        let past = app.buttons["Log a past session"]
        XCTAssertTrue(past.waitForExistence(timeout: 5))
        keep(app, "past-choice")
        past.tap()
        let next = app.buttons["Next"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        keep(app, "past-form")
        app.buttons["Other"].tap()
        XCTAssertTrue(app.textFields["Minutes"].waitForExistence(timeout: 5))
        keep(app, "past-other")
        app.buttons["2 h"].tap()
        next.tap()
        // Where one climbed: grades only is today's way.
        let gradesOnly = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Just count grades'")).firstMatch
        XCTAssertTrue(gradesOnly.waitForExistence(timeout: 5))
        gradesOnly.tap()
        XCTAssertTrue(app.buttons["6B"].waitForExistence(timeout: 5))
        app.buttons["6B"].tap()
        XCTAssertTrue(isInView(app.buttons["Send"], of: app), "the buttons stand below the edge")
        tapSend(in: app)
        XCTAssertTrue(app.staticTexts["Logged 6B · Send"].waitForExistence(timeout: 5))
        XCTAssertTrue(isInView(app.buttons["Undo Logged 6B · Send"], of: app), "Undo stands below the edge")
        keep(app, "past-climbs")
        // The session exists: a swipe down does not lose the way to Done.
        app.staticTexts["Past session"].swipeDown(velocity: .fast)
        let done = app.buttons["Done"]
        for _ in 0..<3 where !done.isHittable {
            app.swipeUp()
        }
        keep(app, "past-end")
        done.tap()
        let started = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Started '")).firstMatch
        XCTAssertTrue(started.waitForExistence(timeout: 10), "its activity did not open")
    }

    /// On a small iPhone the buttons are below the grades' last rows: a climber scrolls to them first.
    private func tapSend(in app: XCUIApplication) {
        let send = app.buttons["Send"]
        for _ in 0..<3 where !isInView(send, of: app) {
            app.swipeUp(velocity: .slow)
        }
        send.tap()
    }

    /// Wholly above the bottom bar, or on a sheet above the screen's edge, once the page has stopped moving.
    private func isInView(_ element: XCUIElement, of app: XCUIApplication) -> Bool {
        RunLoop.current.run(until: Date().addingTimeInterval(0.7))
        let bar = app.buttons["Activity"].firstMatch
        return element.frame.minY >= 0 && element.frame.maxY <= (bar.exists ? bar.frame.minY : app.frame.maxY)
    }

    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn"] + arguments
        app.launch()
        return app
    }

    private func openSession(in app: XCUIApplication) {
        let tab = app.buttons["Session"]
        XCTAssertTrue(tab.waitForExistence(timeout: 20))
        tab.tap()
        XCTAssertTrue(app.buttons["6B"].waitForExistence(timeout: 10) || app.buttons["V5"].exists)
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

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
        app.buttons["6B"].tap()
        XCTAssertTrue(app.staticTexts["How did it go?"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["6B"].frame, grade, "the grades moved when one was picked")
        keep(app, "pad-picked")
        app.buttons["Send"].tap()
        XCTAssertTrue(app.staticTexts["Logged 6B · Send"].waitForExistence(timeout: 5))
        keep(app, "pad-logged")
        app.buttons["Undo Logged 6B · Send"].tap()
        XCTAssertTrue(app.staticTexts["Logged 6B · Send"].waitForNonExistence(timeout: 5))
    }

    func testAFailedSaveKeepsThePick() {
        let app = launch(["-bwTabSamples", "session,grades,failing"])
        openSession(in: app)
        app.buttons["6B"].tap()
        app.buttons["Send"].tap()
        let said = app.staticTexts["6B · Send was not saved. Check your connection and tap Send again."]
        XCTAssertTrue(said.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["6B"].isSelected && app.buttons["Send"].isEnabled)
        keep(app, "pad-failed")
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

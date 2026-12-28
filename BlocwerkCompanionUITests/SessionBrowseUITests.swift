import XCTest

/// Browse during a session (`-bwTabSamples session`): the last boulder of the session's wall, tapped again its browser.
@MainActor
final class SessionBrowseUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testBrowseLeadsToTheLastBoulderAndThenToTheBrowser() {
        let app = launch("session", ["-bwBrowse", "all"])
        let browse = app.buttons["Browse"].firstMatch
        XCTAssertTrue(browse.waitForExistence(timeout: 20))
        app.buttons["Activity"].firstMatch.tap()
        browse.tap()
        let allWalls = app.buttons["All walls"]
        XCTAssertTrue(allWalls.waitForExistence(timeout: 10), "not the boulder browser of the session's wall")
        XCTAssertTrue(browse.isSelected)
        keep(app, "session-browser")

        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Pinky To(e) Pinky'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        for _ in 0..<12 where !row.isHittable {
            app.swipeUp(velocity: .slow)
        }
        row.tap()
        let page = app.buttons["Add Variant"]
        XCTAssertTrue(page.waitForExistence(timeout: 10), "the boulder did not open")

        // Left for the list of walls, then for another tab: Browse still leads to it.
        app.buttons["Blocwerk, go to Home walls"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Home walls"].waitForExistence(timeout: 10))
        app.buttons["Tools"].firstMatch.tap()
        browse.tap()
        XCTAssertTrue(page.waitForExistence(timeout: 10), "Browse did not lead to the last boulder")
        browse.tap()
        XCTAssertTrue(page.waitForNonExistence(timeout: 10))
        XCTAssertTrue(allWalls.waitForExistence(timeout: 5), "the second tap did not lead to the browser")
        // From another page of the wall, too, though the stack is the same.
        app.buttons["Overview"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Overview"].firstMatch.isSelected)
        browse.tap()
        let dot = app.buttons["Boulders"].firstMatch
        expectation(for: NSPredicate(format: "isSelected == true"), evaluatedWith: dot)
        waitForExpectations(timeout: 5)

        for _ in 0..<12 where !allWalls.isHittable {
            app.swipeDown()
        }
        allWalls.tap()
        XCTAssertTrue(app.staticTexts["Home walls"].waitForExistence(timeout: 10), "no way to the other walls")
    }

    func testBrowseLeadsToTheGymOfTheSession() {
        let app = launch("session,gym,gyms")
        let browse = app.buttons["Browse"].firstMatch
        XCTAssertTrue(browse.waitForExistence(timeout: 20))
        browse.tap()
        let allGyms = app.buttons["All gyms"]
        XCTAssertTrue(allGyms.waitForExistence(timeout: 10), "the gym's page is not shown")
        keep(app, "session-gym-page")
        allGyms.tap()
        XCTAssertTrue(app.buttons["Gyms"].waitForExistence(timeout: 10), "no way to the other gyms")
    }

    func testWithoutASessionBrowseLeadsToTheWalls() {
        let app = launch("home")
        let home = app.buttons["Home"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 20))
        home.tap()
        XCTAssertTrue(app.staticTexts["Home walls"].waitForNonExistence(timeout: 10))
        app.buttons["Browse"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Home walls"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["All walls"].exists)
    }

    private func launch(_ samples: String, _ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwProfileFixtures", "YES", "-bwTabSamples", samples, "-tabBarCollapsed", "NO",
        ] + more
        app.launch()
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

import XCTest

/// A link to a gym's page, opened at launch (`-bwOpenLink`).
@MainActor
final class GymLinkUITests: XCTestCase {
    private static let gym = "https://blocwerk.invalid/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001"
    private static let boulders = "\(gym)/boulders/6b1b0c2e-1111-4a6f-9c11-00000000f00"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testABouldersLinkOpensItOverItsGym() {
        let app = launch("\(Self.boulders)1")
        XCTAssertTrue(app.staticTexts["Great warm-up."].waitForExistence(timeout: 20), "the boulder's page did not open")
        keep(app, "gym-link-boulder")
        // The pages have no back button of their own: the swipe from the edge.
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5))
        edge.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
        XCTAssertTrue(app.buttons["Not in a section? Log by grade"].waitForExistence(timeout: 10), "the gym is not under it")
    }

    func testABoulderThatIsGoneSaysSo() {
        let app = launch("\(Self.boulders)5")
        XCTAssertTrue(app.staticTexts["Boulder not found."].waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["Open on the web"].exists)
        keep(app, "gym-link-gone")
    }

    /// A new report's notification leads to the gym's page: who runs the gym finds the reports there.
    func testWhoRunsTheGymFindsItsReports() {
        let team = launch(Self.gym, ["-bwSectionRole", "team"])
        XCTAssertTrue(team.staticTexts["You are its moderator"].waitForExistence(timeout: 20))
        XCTAssertTrue(team.buttons["Reports"].isHittable)
        XCTAssertTrue(team.buttons["Settings"].isHittable)
        keep(team, "gym-link-team")
        team.terminate()

        let climber = launch(Self.gym)
        XCTAssertTrue(climber.staticTexts["Boulder Gym"].waitForExistence(timeout: 20))
        XCTAssertFalse(climber.buttons["Reports"].exists)
    }

    /// Starts on Activity: the link brings the Walls tab up itself.
    private func launch(_ link: String, _ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "activity",
            "-bwWallFixtures", "YES", "-bwTabSamples", "gyms", "-bwOpenLink", link,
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

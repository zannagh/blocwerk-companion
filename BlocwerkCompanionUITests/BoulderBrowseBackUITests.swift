import XCTest

/// Back from a filtered boulder list on a wall: the left-edge swipe and the bar's back link go up one browser level
/// (list, then the card page, then the landing), as the web's back does, and only the landing leaves the wall.
@MainActor
final class BoulderBrowseBackUITests: XCTestCase {
    private let wall = "5c97d764-de30-4729-876a-057113711c6a"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testEdgeSwipeFromAStyleListReturnsToTheLandingBeforeLeavingTheWall() {
        let app = launch(browse: "style:Warmup")
        XCTAssertTrue(app.buttons["Back to Styles"].waitForExistence(timeout: 20))

        UITestSwipes.edgeBack(in: app, at: 0.5)
        XCTAssertTrue(app.buttons["Back to Boulders"].waitForExistence(timeout: 5), "the swipe did not open By Style")
        assertCarouselStayedOnBoulders(in: app)

        UITestSwipes.edgeBack(in: app, at: 0.5)
        let all = landingCard(in: app)
        XCTAssertTrue(all.waitForExistence(timeout: 5), "the swipe did not return to the landing")
        assertCarouselStayedOnBoulders(in: app)

        UITestSwipes.edgeBack(in: app, at: 0.5)
        XCTAssertTrue(all.waitForNonExistence(timeout: 5), "the swipe from the landing did not leave the wall")
    }

    func testBackLinkFromAHoldTypeListReturnsToTheLanding() {
        let app = launch(browse: "hold:Crimp")
        let back = app.buttons["Back to Hold types"]
        XCTAssertTrue(back.waitForExistence(timeout: 20))

        back.tap()
        let up = app.buttons["Back to Boulders"]
        XCTAssertTrue(up.waitForExistence(timeout: 5))
        up.tap()
        XCTAssertTrue(landingCard(in: app).waitForExistence(timeout: 5))
    }

    func testEdgeSwipeFromAllBouldersReturnsToTheLanding() {
        let app = launch(browse: "all")
        XCTAssertTrue(app.buttons["Back to Boulders"].waitForExistence(timeout: 20))

        UITestSwipes.edgeBack(in: app, at: 0.5)
        XCTAssertTrue(landingCard(in: app).waitForExistence(timeout: 5), "the swipe did not return to the landing")
        assertCarouselStayedOnBoulders(in: app)
    }

    /// The swipe was the back step: the wall's page carousel under it did not turn with it.
    private func assertCarouselStayedOnBoulders(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let dot = app.buttons["Boulders"]
        XCTAssertTrue(dot.exists && dot.isSelected, "the wall's carousel turned with the swipe", file: file, line: line)
    }

    private func landingCard(in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "All boulders")).firstMatch
    }

    private func launch(browse: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            // A placeholder instance gets past the welcome page; the fixtures stand in for it.
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwOpenWall", wall, "-bwWallPage", "boulders", "-bwBrowse", browse,
        ]
        app.launch()
        return app
    }
}

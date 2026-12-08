import XCTest

/// The boulder page from the captured fixtures: the swipe back from the left edge, and the log buttons, which a tap
/// fires and a swipe across them does not.
@MainActor
final class BoulderGestureUITests: XCTestCase {
    private let wall = "5c97d764-de30-4729-876a-057113711c6a"
    private let boulder = "7ec12dff-470d-4173-a9fd-e5addb1db58c"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testLeftEdgeSwipeGoesBackFromTheBoulderPage() {
        edgeSwipeGoesBack(at: 0.5)
    }

    /// Low on the page, away from the photo (whose press-and-hold lens follows every touch).
    func testLeftEdgeSwipeLowOnThePageGoesBack() {
        edgeSwipeGoesBack(at: 0.85)
    }

    /// A slower swipe, as a thumb makes it.
    func testSlowLeftEdgeSwipeGoesBack() {
        edgeSwipeGoesBack(at: 0.85, velocity: .slow)
    }

    private func edgeSwipeGoesBack(at height: CGFloat, velocity: XCUIGestureVelocity = .fast) {
        let app = launchOnBoulder()
        let attempt = app.buttons["Attempt"]
        XCTAssertTrue(attempt.waitForExistence(timeout: 20))
        attach(app, "before edge swipe at \(height)")

        UITestSwipes.edgeBack(in: app, at: height, velocity: velocity)

        XCTAssertTrue(attempt.waitForNonExistence(timeout: 5), "the edge swipe did not leave the boulder page")
        attach(app, "after edge swipe at \(height)")
    }

    func testTapOnAttemptLogsIt() {
        let app = launchOnBoulder()
        let attempt = app.buttons["Attempt"]
        XCTAssertTrue(attempt.waitForExistence(timeout: 20))

        attempt.tap()

        XCTAssertTrue(app.staticTexts["Attempt logged"].waitForExistence(timeout: 5))
    }

    func testSwipeAcrossTheLogButtonsLogsNothing() {
        let app = launchOnBoulder()
        let attempt = app.buttons["Attempt"]
        XCTAssertTrue(attempt.waitForExistence(timeout: 20))

        // Starts on Attempt and moves sideways, as a swipe over the bar does; once within the button, once across.
        UITestSwipes.sideways(from: attempt, by: 40)
        UITestSwipes.sideways(from: attempt, by: 220)
        UITestSwipes.sideways(from: app.buttons["Flash"], by: -220)

        for title in ["Attempt logged", "Send logged", "Flash logged"] {
            XCTAssertFalse(app.staticTexts[title].waitForExistence(timeout: 2), "\(title) after a swipe")
        }
        attach(app, "after sideways swipes")
    }

    private func launchOnBoulder() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            // A placeholder instance gets past the welcome page; the fixtures stand in for it.
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwOpenWall", wall, "-bwOpenBoulder", boulder,
        ]
        app.launch()
        return app
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}

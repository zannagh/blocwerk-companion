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

    /// Low on the page, away from the photo (whose press-and-hold lens follows every touch): on the bar's hide strip,
    /// which is as wide as the screen.
    func testLeftEdgeSwipeLowOnThePageGoesBack() {
        edgeSwipeGoesBack(at: 0.85)
    }

    private func edgeSwipeGoesBack(at height: CGFloat) {
        let app = launchOnBoulder()
        let attempt = app.buttons["Attempt"]
        XCTAssertTrue(attempt.waitForExistence(timeout: 20))
        attach(app, "before edge swipe at \(height)")

        UITestSwipes.edgeBack(in: app, at: height)

        XCTAssertTrue(attempt.waitForNonExistence(timeout: 5), "the edge swipe did not leave the boulder page")
        XCTAssertTrue(app.buttons["Hide navigation bar"].exists, "the swipe folded the bar")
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

        // Starts on a button and moves sideways, as a swipe over the bar does: within the button, and across the bar.
        // The "logged" toast lasts two seconds, so each swipe is checked at once.
        for (button, dx) in [("Attempt", 40.0), ("Attempt", 220.0), ("Flash", -40.0), ("Flash", -220.0)] {
            UITestSwipes.sideways(from: app.buttons[button], by: dx)
            XCTAssertFalse(loggedToast(in: app).waitForExistence(timeout: 1), "a swipe of \(dx) pt from \(button) logged it")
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
        // Not forced open by an argument: that would hide a fold, which is saved.
        app.launch()
        let show = app.buttons["Show navigation bar"]
        if show.waitForExistence(timeout: 2) {
            show.tap()
        }
        return app
    }

    /// The toast a log shows: "Attempt logged", "Send logged" or "Flash logged".
    private func loggedToast(in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", " logged")).firstMatch
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}

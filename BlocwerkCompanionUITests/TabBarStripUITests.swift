import XCTest

/// The strip on top of the bottom bar: a tap or a drag downwards folds the bar, a sideways drag does not.
@MainActor
final class TabBarStripUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testASidewaysDragLeavesTheBarOpen() {
        let app = launch()
        let strip = app.buttons["Hide navigation bar"]
        UITestSwipes.sideways(from: strip, by: 150)
        UITestSwipes.sideways(from: strip, by: -150)
        XCTAssertFalse(app.buttons["Show navigation bar"].waitForExistence(timeout: 2), "a sideways drag folded the bar")
    }

    func testATapAndADragDownFoldItAndItComesBack() {
        let app = launch()
        let strip = app.buttons["Hide navigation bar"]
        let show = app.buttons["Show navigation bar"]
        strip.tap()
        XCTAssertTrue(show.waitForExistence(timeout: 5), "a tap did not fold the bar")
        show.tap()
        XCTAssertTrue(strip.waitForExistence(timeout: 5))
        let from = strip.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 5, dy: 60)))
        XCTAssertTrue(show.waitForExistence(timeout: 5), "a drag down did not fold the bar")
        show.tap()
        XCTAssertTrue(strip.waitForExistence(timeout: 5))
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "walls",
            "-bwWallFixtures", "YES",
        ]
        app.launch()
        let show = app.buttons["Show navigation bar"]
        if show.waitForExistence(timeout: 2) {
            show.tap()
        }
        XCTAssertTrue(app.buttons["Hide navigation bar"].waitForExistence(timeout: 20))
        return app
    }
}

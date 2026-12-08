import XCTest

/// The system's swipe back on the Tools tab, whose pages are plain: from the Wall scan tool back to Tools.
@MainActor
final class ToolsSwipeBackUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testLeftEdgeSwipeGoesBackFromATool() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn",
            "-bwInitialTab", "tools", "-bwOpenTool", "wall-scan",
        ]
        app.launch()
        let page = app.staticTexts["Record a scan"]
        XCTAssertTrue(page.waitForExistence(timeout: 20))

        UITestSwipes.edgeBack(in: app, at: 0.5)

        XCTAssertTrue(page.waitForNonExistence(timeout: 5), "the edge swipe did not leave the tool")
    }
}

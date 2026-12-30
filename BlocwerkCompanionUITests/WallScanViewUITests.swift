import XCTest

/// "Show the scan view on kiosks" in the wall's settings, on and off.
@MainActor
final class WallScanViewUITests: XCTestCase {
    private static let toggle = "Show the scan view (zoom and 3D magnifier) on kiosks"
    private static let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testTheScanViewIsSwitchedOn() {
        let app = openSettings()
        let toggle = app.switches[Self.toggle]
        scroll(to: toggle, in: app)
        keep(app, "scanview-off")
        toggle.switches.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Saved: on. The tablet shows the scan view after its next page load."]
            .waitForExistence(timeout: 10))
        keep(app, "scanview-on")
        XCUIDevice.shared.appearance = .dark
        keep(app, "scanview-on-dark")
    }

    func testTheSwitchWithTheLargestText() {
        let app = openSettings(Self.largest)
        scroll(to: app.switches[Self.toggle], in: app)
        keep(app, "scanview-largest-switch")
        for step in 1...3 {
            app.swipeUp(velocity: .slow)
            keep(app, "scanview-largest-\(step)")
        }
    }

    private func openSettings(_ more: [String] = []) -> XCUIApplication {
        XCUIDevice.shared.appearance = .light
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "settings",
        ] + more
        app.launch()
        XCTAssertTrue(app.staticTexts["Wall Settings"].waitForExistence(timeout: 60))
        return app
    }

    private func scroll(to element: XCUIElement, in app: XCUIApplication) {
        // Above the tab bar, which covers the page's lower edge.
        let edge = app.frame.height * 0.8
        for _ in 0..<40 where !element.isHittable || element.frame.maxY > edge {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(element.isHittable, "not reachable by scrolling")
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

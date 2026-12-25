import XCTest

/// The heat map's numbers on the wall's photo, with a picture of each step.
@MainActor
final class HeatNumbersUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testTheNumbersWithTheButtonAndCloseUp() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a",
        ]
        app.launch()
        let heat = app.buttons["Show how often each area is used"].firstMatch
        XCTAssertTrue(heat.waitForExistence(timeout: 60), "no heat button")
        for _ in 0..<4 where !heat.isHittable {
            app.swipeUp(velocity: .slow)
        }
        heat.tap()
        let numbers = app.buttons["Show how many boulders use each hold"].firstMatch
        XCTAssertTrue(numbers.waitForExistence(timeout: 5))
        keep("cloud", of: app)
        numbers.tap()
        XCTAssertTrue(numbers.isSelected)
        keep("numbers", of: app)
        numbers.tap()
        // Above the buttons, in the photo's middle.
        heat.coordinate(withNormalizedOffset: CGVector(dx: 4, dy: -2)).doubleTap()
        _ = app.staticTexts["never there"].waitForExistence(timeout: 1)
        XCTAssertFalse(numbers.isSelected)
        keep("close-up", of: app)
    }

    private func keep(_ name: String, of app: XCUIApplication) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

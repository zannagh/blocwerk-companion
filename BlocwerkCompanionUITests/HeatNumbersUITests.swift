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

    func testTheUsageColoursInPlaceOfTheCloud() {
        defer { XCUIDevice.shared.appearance = .light }
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a",
        ]
        app.launch()
        XCUIDevice.shared.appearance = .dark
        let heat = app.buttons["Show how often each area is used"].firstMatch
        XCTAssertTrue(heat.waitForExistence(timeout: 60), "no heat button")
        for _ in 0..<4 where !heat.isHittable {
            app.swipeUp(velocity: .slow)
        }
        heat.tap()
        let colours = app.buttons["Colour each hold by how many boulders use it"].firstMatch
        XCTAssertTrue(colours.waitForExistence(timeout: 5))
        keep("colours-cloud", of: app)
        colours.tap()
        XCTAssertTrue(colours.isSelected)
        let legend = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH 'Boulders per hold.'")).firstMatch
        XCTAssertTrue(legend.waitForExistence(timeout: 5), "no legend")
        let numbers = app.buttons["Show how many boulders use each hold"].firstMatch
        XCTAssertFalse(numbers.exists, "the # button stays")
        keep("colours-1x", of: app)
        // A tapped hold keeps its outline and label above the colours.
        let panel = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Wall panel 0,0'")).firstMatch
        panel.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.3)).tap()
        _ = app.staticTexts["never there"].waitForExistence(timeout: 1)
        keep("colours-tapped", of: app)
        // Off and on again, the look is kept.
        heat.tap()
        heat.tap()
        XCTAssertTrue(colours.waitForExistence(timeout: 5) && colours.isSelected)
        // Above the buttons, in the photo's middle.
        let above = heat.coordinate(withNormalizedOffset: CGVector(dx: 4, dy: -2))
        above.doubleTap()
        _ = app.staticTexts["never there"].waitForExistence(timeout: 1)
        keep("colours-close-up", of: app)
        XCUIDevice.shared.appearance = .light
        _ = app.staticTexts["never there"].waitForExistence(timeout: 2)
        keep("colours-light", of: app)
        colours.tap()
        XCTAssertFalse(colours.isSelected)
        XCTAssertTrue(numbers.waitForExistence(timeout: 5), "the cloud's # button is not back")
        XCTAssertFalse(legend.exists)
    }

    private func keep(_ name: String, of app: XCUIApplication) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

import XCTest

/// The heat map as a layer of the hold editor (`-bwHoldChanges`), with a picture of each step.
@MainActor
final class HoldHeatUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testTheHeatMapItsScaleAndAHighlight() {
        XCUIDevice.shared.appearance = .light
        lookAtTheHeat(launch(), "heat")
    }

    func testTheHeatMapInTheDark() {
        XCUIDevice.shared.appearance = .dark
        lookAtTheHeat(launch(), "heat-dark")
    }

    func testTheHeatMapInTheLargestText() {
        lookAtTheHeat(launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]), "heat-largest")
    }

    private func lookAtTheHeat(_ app: XCUIApplication, _ name: String) {
        let scale = app.descendants(matching: .any).matching(
            NSPredicate(format: "label == %@", "Colour scale from not used to heavily used, up to 9 boulders")).firstMatch
        layers(in: app).tap()
        let toggle = app.switches["Heat map"].firstMatch
        for _ in 0..<4 where !(toggle.exists && toggle.isHittable) {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(toggle.waitForExistence(timeout: 5), "no switch for the heat map")
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        keep(name + "-sheet", of: app)
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(scale.waitForExistence(timeout: 5), "no scale")
        XCTAssertTrue(layers(in: app).isHittable)
        keep(name, of: app)

        layers(in: app).tap()
        let usage = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Usage,")).firstMatch
        XCTAssertTrue(usage.waitForExistence(timeout: 5), "the sheet did not show")
        usage.tap()
        XCTAssertTrue(app.buttons["Next hold"].waitForExistence(timeout: 5))
        XCTAssertTrue(scale.exists)
        keep(name + "-usage", of: app)
        app.buttons["Next hold"].tap()
        XCTAssertTrue(app.buttons["Let go of this hold"].waitForExistence(timeout: 5), "the walk picked no hold")
        XCTAssertTrue(scale.waitForNonExistence(timeout: 5), "the scale stays beside the card")
        keep(name + "-card", of: app)
    }

    private func layers(in app: XCUIApplication) -> XCUIElement {
        app.buttons["Layers and highlights"].firstMatch
    }

    private func keep(_ name: String, of app: XCUIApplication) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }

    private func launch(_ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES", "-bwHoldChanges", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "holds",
        ] + more
        app.launch()
        XCTAssertTrue(layers(in: app).waitForExistence(timeout: 60), "the button did not show")
        return app
    }
}

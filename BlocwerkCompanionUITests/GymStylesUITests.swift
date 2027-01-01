import XCTest

/// Styles and hold types of a gym's boulders (`-bwTabSamples gyms -bwStyles YES`).
@MainActor
final class GymStylesUITests: XCTestCase {
    private static let gym = "https://blocwerk.invalid/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAVoteIsGivenAndTheListFilteredByIt() {
        let app = launch(["-bwTabSamples", "gyms"])
        XCTAssertTrue(app.buttons["Gyms"].waitForExistence(timeout: 20))
        app.buttons["Gyms"].tap()
        let gym = row("Boulder Gym", in: app)
        XCTAssertTrue(gym.waitForExistence(timeout: 5))
        scroll(to: gym, in: app)
        gym.tap()
        let section = row("Slab left of the entrance", in: app)
        XCTAssertTrue(section.waitForExistence(timeout: 10))
        scroll(to: section, in: app, tries: 14)
        section.tap()
        XCTAssertTrue(app.staticTexts["6 boulders"].waitForExistence(timeout: 5))
        let yellow = row("Yellow", in: app)
        scroll(to: yellow, in: app, tries: 14)
        yellow.tap()
        let dynamic = app.buttons["Dynamic, 1 climber"]
        XCTAssertTrue(dynamic.waitForExistence(timeout: 5))
        scroll(to: dynamic, in: app, tries: 14)
        dynamic.tap()
        let mine = app.buttons["Dynamic, 2 climbers"]
        XCTAssertTrue(mine.waitForExistence(timeout: 5))
        XCTAssertTrue(mine.isSelected)
        keep(app, "styles-card")
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5))
        edge.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
        let filter = app.buttons["Style or holds, Any"]
        XCTAssertTrue(filter.waitForExistence(timeout: 5))
        for _ in 0..<8 where !filter.isHittable {
            app.swipeDown(velocity: .slow)
        }
        filter.tap()
        app.buttons["Dynamic"].tap()
        let gymSays = heading("The gym says dynamic", in: app)
        XCTAssertTrue(gymSays.waitForExistence(timeout: 5))
        let climbers = heading("Climbers say dynamic", in: app)
        scroll(to: climbers, in: app)
        XCTAssertTrue(climbers.exists)
        keep(app, "styles-list")
    }

    func testTheGymHidesATag() {
        let yellow = "\(Self.gym)/boulders/6b1b0c2e-1111-4a6f-9c11-00000000f001"
        let app = launch(["-bwTabSamples", "gyms", "-bwSectionRole", "team", "-bwOpenLink", yellow])
        let shown = app.buttons["What the gym shows"]
        XCTAssertTrue(shown.waitForExistence(timeout: 20))
        scroll(to: shown, in: app, tries: 14)
        shown.tap()
        let hide = app.buttons["Hide Power"]
        XCTAssertTrue(hide.waitForExistence(timeout: 5))
        scroll(to: hide, in: app)
        keep(app, "styles-shown")
        hide.tap()
        XCTAssertTrue(app.buttons["Show Power again"].waitForExistence(timeout: 5))
        keep(app, "styles-hidden")
    }

    func testTheMapIsFilteredAndShowsPaleDots() {
        let app = launch(["-bwTabSamples", "gyms,map", "-bwOpenLink", Self.gym])
        XCTAssertTrue(app.buttons["Filter"].waitForExistence(timeout: 20))
        app.buttons["Filter"].tap()
        let filter = app.buttons["Style or holds, Any"]
        XCTAssertTrue(filter.waitForExistence(timeout: 5))
        scroll(to: filter, in: app)
        filter.tap()
        app.buttons["Dynamic"].tap()
        let show = app.buttons.matching(NSPredicate(format: "label MATCHES %@", "Show [0-9]+ boulders?")).firstMatch
        scroll(to: show, in: app)
        show.tap()
        let map = app.descendants(matching: .any)["gym-map"]
        let said = NSPredicate(format: "value CONTAINS %@", "Dynamic. Pale dots are what climbers say.")
        XCTAssertEqual(XCTWaiter().wait(for: [expectation(for: said, evaluatedWith: map)], timeout: 5), .completed)
        keep(app, "styles-map")
    }

    private func launch(_ more: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "walls",
            "-bwWallFixtures", "YES", "-bwStyles", "YES",
        ] + more
        app.launch()
        return app
    }

    private func row(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    /// The overline writes it in capitals.
    private func heading(_ text: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", text)).firstMatch
    }

    private func scroll(to element: XCUIElement, in app: XCUIApplication, tries: Int = 6) {
        for _ in 0..<tries where !element.isHittable {
            app.swipeUp(velocity: .slow)
        }
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

import XCTest

/// A gym's sections and their boulders (`-bwTabSamples gyms`).
@MainActor
final class GymSectionUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testASectionIsFilteredAndItsArchiveOpens() {
        let app = openGym()
        XCTAssertFalse(app.buttons["6B"].isHittable, "the pad is open above or below the sections")
        let section = row("Slab left of the entrance", in: app)
        scroll(to: section, in: app)
        keep(app, "section-list")
        section.tap()
        XCTAssertTrue(app.staticTexts["6 boulders"].waitForExistence(timeout: 5))
        keep(app, "section-page")
        app.buttons["Blue"].tap()
        XCTAssertTrue(app.buttons["Blue"].isSelected)
        XCTAssertTrue(boulder("Left arete", in: app).exists)
        XCTAssertFalse(boulder("Yellow", in: app).exists)
        keep(app, "section-blue")
        app.buttons["Blue"].tap()
        let archive = app.buttons["Boulders that stood here before"]
        scroll(to: archive, in: app)
        keep(app, "section-end")
        archive.tap()
        XCTAssertTrue(app.staticTexts["Archive of Slab left of the entrance"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Boulders that stood here before"].isHittable)
        keep(app, "section-archive")
    }

    func testAnEmptySectionSaysSo() {
        let app = openGym()
        let section = row("Cave", in: app)
        scroll(to: section, in: app)
        section.tap()
        XCTAssertTrue(app.staticTexts["No boulders here right now."].waitForExistence(timeout: 5))
        keep(app, "section-empty")
    }

    func testTheSectionWithTheLargestText() {
        let app = openGym(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let section = row("Slab left of the entrance", in: app)
        scroll(to: section, in: app, tries: 14)
        section.tap()
        XCTAssertTrue(app.staticTexts["6 boulders"].waitForExistence(timeout: 5))
        keep(app, "section-largest-top")
        app.swipeUp()
        keep(app, "section-largest")
    }

    private func openGym(_ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "walls",
            "-bwWallFixtures", "YES", "-bwTabSamples", "gyms",
        ] + more
        app.launch()
        XCTAssertTrue(app.buttons["Gyms"].waitForExistence(timeout: 20))
        app.buttons["Gyms"].tap()
        let gym = row("Boulder Gym", in: app)
        XCTAssertTrue(gym.waitForExistence(timeout: 5))
        scroll(to: gym, in: app)
        gym.tap()
        XCTAssertTrue(app.buttons["Not in a section? Log by grade"].waitForExistence(timeout: 10))
        return app
    }

    private func row(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func boulder(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS 'Grade'", name)).firstMatch
    }

    private func scroll(to element: XCUIElement, in app: XCUIApplication, tries: Int = 6) {
        for _ in 0..<tries where !element.isHittable {
            app.swipeUp(velocity: .slow)
        }
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

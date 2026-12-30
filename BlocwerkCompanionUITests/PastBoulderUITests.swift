import XCTest

/// A past session in a gym with its boulders ticked off (`-bwTabSamples gyms,map`).
@MainActor
final class PastBoulderUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testBouldersArePickedByTheirSectionAndSaved() {
        let app = openSheet()
        let section = button(startingWith: "Sawtooth", in: app)
        reach(section, in: app)
        section.tap()
        // The first dot of the picture, Red's.
        let map = app.descendants(matching: .any)["section-map"]
        reach(map, in: app)
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.318, dy: 0.27)).tap()
        XCTAssertTrue(app.sheets.buttons["Send"].waitForExistence(timeout: 5), "the dot asks nothing")
        app.sheets.buttons["Send"].tap()
        XCTAssertTrue(app.staticTexts["1 boulder picked"].waitForExistence(timeout: 5))
        pick("Flash", on: "Green", in: app)
        XCTAssertTrue(app.staticTexts["2 boulders picked"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Save with 2 boulders"].exists)
        // Back to the section's name, so the picture has its map with the marks.
        for _ in 0..<6 where section.frame.minY < app.frame.height * 0.12 {
            app.swipeDown(velocity: .slow)
        }
        keep(app, "past-boulders")
        let green = button(startingWith: "Green", in: app)
        reach(green, in: app)
        green.tap()
        app.sheets.buttons["Remove"].tap()
        let save = app.buttons["Save with 1 boulder"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        reach(save, in: app)
        save.tap()
        // The heading is shown in capitals, and labelled so.
        let heading = app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "Logged so far")).firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: 10))
        let logged = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Red")).firstMatch
        XCTAssertTrue(logged.waitForExistence(timeout: 5), "the boulder is not listed")
        keep(app, "past-boulders-saved")
    }

    func testTheBouldersWithTheLargestText() {
        let app = openSheet(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let section = button(startingWith: "Sawtooth", in: app)
        reach(section, in: app)
        section.tap()
        let red = button(startingWith: "Red", in: app)
        reach(red, in: app)
        XCTAssertTrue(red.isHittable)
        keep(app, "past-boulders-largest")
    }

    private func openSheet(_ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "walls",
            "-bwWallFixtures", "YES", "-bwTabSamples", "gyms,map,older",
        ] + more
        app.launch()
        let gyms = app.buttons["Gyms"]
        XCTAssertTrue(gyms.waitForExistence(timeout: 20))
        gyms.tap()
        let gym = button(startingWith: "Boulder Gym", in: app)
        XCTAssertTrue(gym.waitForExistence(timeout: 5))
        reach(gym, in: app)
        gym.tap()
        app.turnGym(to: "Sections")
        let fold = app.buttons["Not in a section? Log by grade"]
        XCTAssertTrue(fold.waitForExistence(timeout: 5))
        fold.tap()
        let past = app.buttons["Log a past session"]
        for _ in 0..<8 where !past.waitForExistence(timeout: 1) {
            app.swipeUp(velocity: .slow)
        }
        reach(past, in: app)
        past.tap()
        // An instance without open past sessions: the times, then today's form with the boulders.
        let times = app.buttons["Next"]
        XCTAssertTrue(times.waitForExistence(timeout: 10))
        times.tap()
        XCTAssertTrue(app.buttons["Next: add climbs"].waitForExistence(timeout: 10))
        return app
    }

    private func pick(_ result: String, on boulder: String, in app: XCUIApplication) {
        let row = button(startingWith: boulder, in: app)
        reach(row, in: app)
        row.tap()
        // The page behind the sheet has a grade pad with buttons of these names.
        let choice = app.sheets.buttons[result]
        XCTAssertTrue(choice.waitForExistence(timeout: 5))
        choice.tap()
    }

    /// Scrolls until it can be tapped, once the page has stopped.
    private func reach(_ element: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(element.waitForExistence(timeout: 5))
        for _ in 0..<14 where !element.isHittable {
            app.swipeUp(velocity: .slow)
        }
        var last = element.frame
        for _ in 0..<20 {
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
            if element.frame == last {
                break
            }
            last = element.frame
        }
    }

    private func button(startingWith label: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

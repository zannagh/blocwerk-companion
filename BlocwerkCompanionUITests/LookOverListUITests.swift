import XCTest

/// The look-over's list over the fixtures: a line answered and taken back, "use the new hold" per boulder, a group
/// button and the two views.
@MainActor
final class LookOverListUITests: XCTestCase {
    private static let wall = "https://blocwerk.invalid/walls/5c97d764-de30-4729-876a-057113711c6a"
    private let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.appearance = .light
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testALineIsAnsweredAndTakenBack() {
        let app = launch()
        keep(app, "list")
        let line = line(app, "The yellow hold")
        tap(app, line)
        XCTAssertEqual(line.value as? String, "Open")
        let same = app.buttons["Same hold"].firstMatch
        reach(app, same)
        keep(app, "list-open")
        same.tap()
        XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: 10), "no Undo at the answered line")
        keep(app, "list-answered")
        tap(app, app.buttons["Undo"])
        XCTAssertTrue(app.buttons["Same hold"].waitForExistence(timeout: 10), "the line is not open again")
    }

    func testTheNewHoldIsAskedPerBoulder() {
        let app = launch()
        tap(app, line(app, "The red hold"))
        tap(app, app.buttons["Boulders should use the new hold"].firstMatch)
        XCTAssertTrue(app.staticTexts["Should this boulder use the new hold in that place?"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Merge into the new hold"].exists)
        app.segmentedControls["newhold-Old Friend"].buttons["No"].tap()
        XCTAssertTrue(app.staticTexts["Old Friend becomes historic, because its hold is gone."].waitForExistence(timeout: 5))
        keep(app, "boulders")
        tap(app, app.buttons["Move 2, retire 1"])
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Some boulders use the new hold")).firstMatch.waitForExistence(timeout: 10))
    }

    func testAGroupButtonAsksBeforeItAnswers() {
        let app = launch()
        let group = app.buttons["group-settle-UnsureMatch"]
        reach(app, group)
        XCTAssertEqual(group.label, "Mark the 3 unsure matches on boulders as same hold")
        group.tap()
        let question = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "that a boulder uses as the same hold"))
        XCTAssertTrue(question.firstMatch.waitForExistence(timeout: 10), "not asked")
        keep(app, "group-question")
        let confirm = app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != %@", group.label, "group-settle-UnsureMatch"))
        confirm.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["3 answered."].waitForExistence(timeout: 10))
        XCTAssertFalse(group.exists, "nothing is open, so no button")
    }

    func testAllFindingsShowsTheHoldsNoBoulderUses() {
        let app = launch()
        let onBoulders = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "On boulders")).firstMatch
        XCTAssertTrue(onBoulders.isSelected)
        XCTAssertFalse(line(app, "The white hold").exists)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "All findings")).firstMatch.tap()
        reach(app, line(app, "The white hold"))
        keep(app, "all-findings")
    }

    func testTheListInTheDarkAndOneByOne() {
        XCUIDevice.shared.appearance = .dark
        let app = launch()
        keep(app, "list-dark")
        app.segmentedControls.buttons["One by one"].tap()
        XCTAssertTrue(app.buttons["Skip for now"].waitForExistence(timeout: 10))
        keep(app, "deck")
    }

    func testTheListAtTheLargestText() {
        let app = launch(largest)
        keep(app, "list-largest")
        let line = line(app, "The purple hold")
        reach(app, line)
        keep(app, "list-largest-line")
        line.tap()
        reach(app, app.buttons["Not there any more"].firstMatch)
        keep(app, "list-largest-open")
    }

    private func launch(_ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwOpenLink", "\(Self.wall)", "-bwLookOverSample", "YES", "-bwLookOverList", "YES",
        ] + more
        app.launch()
        let chip = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "All findings")).firstMatch
        XCTAssertTrue(chip.waitForExistence(timeout: 30), "the list did not open")
        return app
    }

    private func line(_ app: XCUIApplication, _ hold: String) -> XCUIElement {
        app.buttons.matching(identifier: "lookover-line").matching(NSPredicate(format: "label CONTAINS %@", hold)).firstMatch
    }

    /// Scrolls until the element is clear of the screen's foot.
    private func reach(_ app: XCUIApplication, _ element: XCUIElement) {
        for _ in 0..<12 where !element.exists || !element.isHittable || element.frame.maxY > app.frame.maxY - 40 {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(element.isHittable, "\(element) is not in reach")
    }

    private func tap(_ app: XCUIApplication, _ element: XCUIElement) {
        reach(app, element)
        element.tap()
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

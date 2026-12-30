import XCTest

/// Adding, editing and archiving the boulders of a gym's section, and changing the section (`-bwTabSamples gyms -bwSectionRole team`).
@MainActor
final class GymSectionChangeUITests: XCTestCase {
    private static let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testBouldersAreAddedOneAfterTheOther() {
        let app = openSection("team")
        app.buttons["Add boulders"].tap()
        let add = app.buttons["Add boulder"]
        XCTAssertTrue(app.buttons["Black"].waitForExistence(timeout: 5))
        keep(app, "add-empty")
        app.buttons["Orange"].tap()
        app.buttons["6B"].tap()
        scroll(to: add, in: app)
        XCTAssertTrue(add.isEnabled)
        keep(app, "add-day")
        add.tap()
        XCTAssertTrue(app.staticTexts["Added: Orange, 6B"].waitForExistence(timeout: 5))
        keep(app, "add-added")
        XCTAssertTrue(app.buttons["Blue"].isHittable, "the page did not go back up for the next one")
        app.buttons["Blue"].tap()
        app.buttons["6B"].tap()
        let another = app.buttons["It's another one, add it"]
        scroll(to: another, in: app)
        XCTAssertTrue(another.isHittable)
        XCTAssertTrue(app.staticTexts["Added just now: 1"].exists)
        keep(app, "add-similar")
        keepDark(app, "add-dark")
    }

    func testAClimberChangesTheirBoulderButNotItsGrade() {
        let app = openBoulder("Yellow", role: "climber")
        XCTAssertFalse(app.buttons["Bring it back"].exists)
        keep(app, "actions-climber")
        app.buttons["Edit"].tap()
        XCTAssertTrue(app.staticTexts["The gym's team decides the grade. You can vote on it once you logged the boulder."].waitForExistence(timeout: 5))
        keep(app, "edit-climber")
        let save = app.buttons["Save"]
        scroll(to: save, in: app)
        save.tap()
        XCTAssertTrue(app.buttons["It's gone from the wall"].waitForExistence(timeout: 5))
    }

    func testTheTeamMarksABoulderAsGone() {
        let app = openBoulder("Yellow", role: "team")
        app.buttons["It's gone from the wall"].tap()
        XCTAssertTrue(app.buttons["It's gone"].waitForExistence(timeout: 5))
        keep(app, "archive-question")
        app.buttons["It's gone"].tap()
        XCTAssertTrue(app.buttons["Edit"].waitForExistence(timeout: 5))
    }

    func testTheTeamBringsBouldersBack() {
        bringBack("back")
    }

    func testBringingBackWithTheLargestText() {
        bringBack("back-largest", Self.largest)
    }

    func testAddingWithTheLargestText() {
        let app = openSection("team", Self.largest)
        scroll(to: app.buttons["Add boulders"], in: app)
        app.buttons["Add boulders"].tap()
        XCTAssertTrue(app.staticTexts["Colour of the holds"].waitForExistence(timeout: 5))
        keep(app, "add-largest-top")
        for step in 1...4 {
            app.swipeUp()
            keep(app, "add-largest-\(step)")
        }
    }

    func testTheTeamChangesASection() {
        manage("manage")
    }

    func testChangingASectionWithTheLargestText() {
        manage("manage-largest", Self.largest)
    }

    func testAClosedSectionIsFoundAndASectionAdded() {
        let app = openGym("team")
        let closed = app.buttons["Closed sections (1)"]
        XCTAssertTrue(closed.waitForExistence(timeout: 10))
        scroll(to: closed, in: app)
        closed.tap()
        keep(app, "gym-closed")
        app.buttons["Old barn"].tap()
        XCTAssertTrue(app.staticTexts["This section is closed."].waitForExistence(timeout: 5))
        app.buttons["Change this section"].tap()
        XCTAssertTrue(app.buttons["Open this section again"].waitForExistence(timeout: 5))
        keep(app, "manage-closed")
    }

    func testASectionIsAddedAndOpens() {
        let app = openGym("team")
        app.turnGym(to: "Info")
        app.buttons["gym-sections"].tap()
        let field = app.textFields["Name of the section"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Roof")
        keep(app, "gym-add")
        app.buttons["Add"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Roof is added."].waitForExistence(timeout: 5))
        keep(app, "gym-added")
        app.buttons["Add its boulders"].tap()
        XCTAssertTrue(app.staticTexts["No boulders here right now."].waitForExistence(timeout: 5))
    }

    private func manage(_ name: String, _ more: [String] = []) {
        let app = openSection("team", more)
        let change = app.buttons["Change this section"]
        scroll(to: change, in: app, tries: 25)
        change.tap()
        let undo = app.buttons["Undo the last reset"]
        scroll(to: undo, in: app)
        keep(app, "\(name)-card")
        keepDark(app, "\(name)-card-dark")
        undo.tap()
        XCTAssertTrue(app.buttons["Bring back"].waitForExistence(timeout: 5))
        keep(app, "\(name)-question")
        app.buttons["Bring back"].tap()
        XCTAssertTrue(app.staticTexts["12 boulders brought back."].waitForExistence(timeout: 5))
    }

    private func bringBack(_ name: String, _ more: [String] = []) {
        let app = openBoulder("Project", role: "team", more)
        let all = app.buttons["Bring back 3 this climber marked as gone"]
        scroll(to: all, in: app)
        XCTAssertTrue(app.buttons["Bring it back"].exists)
        keep(app, "\(name)-actions")
        keepDark(app, "\(name)-actions-dark")
        all.tap()
        XCTAssertTrue(app.buttons["Bring them back"].waitForExistence(timeout: 5))
        keep(app, "\(name)-question")
        app.buttons["Bring them back"].tap()
        XCTAssertTrue(app.staticTexts["3 boulders brought back."].waitForExistence(timeout: 5))
        keep(app, "\(name)-done")
    }

    private func openBoulder(_ name: String, role: String, _ more: [String] = []) -> XCUIApplication {
        let app = openSection(role, more)
        let boulder = row(name, in: app)
        scroll(to: boulder, in: app, tries: 20)
        boulder.tap()
        XCTAssertTrue(app.buttons["More for this boulder"].waitForExistence(timeout: 5))
        return app
    }

    private func openSection(_ role: String, _ more: [String] = []) -> XCUIApplication {
        let app = openGym(role, more)
        let section = row("Slab left of the entrance", in: app)
        XCTAssertTrue(section.waitForExistence(timeout: 10))
        scroll(to: section, in: app, tries: 14)
        section.tap()
        XCTAssertTrue(app.staticTexts["6 boulders"].waitForExistence(timeout: 5))
        return app
    }

    private func openGym(_ role: String, _ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "walls",
            "-bwWallFixtures", "YES", "-bwTabSamples", "gyms", "-bwSectionRole", role,
        ] + more
        app.launch()
        XCTAssertTrue(app.buttons["Gyms"].waitForExistence(timeout: 20))
        app.buttons["Gyms"].tap()
        let gym = row("Boulder Gym", in: app)
        XCTAssertTrue(gym.waitForExistence(timeout: 10))
        scroll(to: gym, in: app, tries: 14)
        gym.tap()
        return app
    }

    private func row(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func scroll(to element: XCUIElement, in app: XCUIApplication, tries: Int = 6) {
        for _ in 0..<tries where !element.isHittable {
            app.swipeUp(velocity: .slow)
        }
    }

    private func keepDark(_ app: XCUIApplication, _ name: String) {
        XCUIDevice.shared.appearance = .dark
        keep(app, name)
        XCUIDevice.shared.appearance = .light
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

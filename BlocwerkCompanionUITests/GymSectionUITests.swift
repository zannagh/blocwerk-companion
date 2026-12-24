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

    func testABoulderOpensWithItsLogsAndComments() {
        walkBoulder(openSection(), "boulder")
    }

    func testABoulderWithTheLargestText() {
        walkBoulder(openSection(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]), "boulder-largest")
    }

    func testADisputedGradeIsMarkedAndVotedOn() {
        walkVotes(openSection(["-bwDisputes", "YES", "-bwGradeVotes", "climber"]), "votes")
    }

    func testADisputedGradeWithTheLargestText() {
        walkVotes(
            openSection([
                "-bwDisputes", "YES", "-bwGradeVotes", "setter",
                "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
            ]),
            "votes-largest")
    }

    func testTheAverageStars() {
        for average in ["3.5", "4.2", "4.9"] {
            showStars(average, name: "stars-\(average.replacingOccurrences(of: ".", with: ""))")
        }
    }

    func testTheAverageStarsWithTheLargestText() {
        showStars(
            "4.2", name: "stars-largest",
            ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
    }

    func testAnArchivedBoulderSaysSo() {
        let app = openSection()
        let archive = app.buttons["Boulders that stood here before"]
        scroll(to: archive, in: app, tries: 10)
        archive.tap()
        XCTAssertTrue(app.staticTexts["Archive of Slab left of the entrance"].waitForExistence(timeout: 5))
        let project = row("Project", in: app)
        scroll(to: project, in: app)
        project.tap()
        XCTAssertTrue(app.staticTexts["This boulder is gone from the wall. You can still log it."].waitForExistence(timeout: 5))
        keep(app, "boulder-archived")
    }

    private func openSection(_ more: [String] = []) -> XCUIApplication {
        let app = openGym(more)
        let section = row("Slab left of the entrance", in: app)
        scroll(to: section, in: app, tries: 14)
        section.tap()
        XCTAssertTrue(app.staticTexts["6 boulders"].waitForExistence(timeout: 5))
        return app
    }

    private func showStars(_ average: String, name: String, _ more: [String] = []) {
        let app = openSection(["-bwAverage", average] + more)
        let yellow = row("Yellow", in: app)
        scroll(to: yellow, in: app, tries: 14)
        yellow.tap()
        let stars = app.staticTexts["\(average) of 5 stars"]
        XCTAssertTrue(stars.waitForExistence(timeout: 5))
        scroll(to: stars, in: app, tries: 14)
        // Up to the middle and no further, so the card around them is in the picture.
        for _ in 0..<8 where stars.frame.midY > app.frame.height * 0.5 {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.7))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -120)), withVelocity: .slow, thenHoldForDuration: 0.2)
        }
        XCTAssertTrue(stars.isHittable, "the stars are not in the picture")
        keep(app, name)
        app.terminate()
    }

    private func walkVotes(_ app: XCUIApplication, _ name: String) {
        let yellow = row("Yellow", in: app)
        scroll(to: yellow, in: app, tries: 14)
        XCTAssertTrue(yellow.label.contains("Grade 5+, disputed, counts as about 6A for now"), yellow.label)
        if yellow.frame.maxY > app.frame.height * 0.8 {
            app.swipeUp(velocity: .slow)
        }
        keep(app, "\(name)-list")
        yellow.tap()
        XCTAssertTrue(app.buttons["More for this boulder"].waitForExistence(timeout: 5))
        keep(app, "\(name)-top")
        let votes = app.staticTexts["Grade votes"]
        XCTAssertTrue(votes.waitForExistence(timeout: 5))
        scroll(to: votes, in: app, tries: 14)
        app.swipeUp(velocity: .slow)
        keep(app, "\(name)-card")
    }

    private func walkBoulder(_ app: XCUIApplication, _ name: String) {
        let yellow = row("Yellow", in: app)
        scroll(to: yellow, in: app, tries: 14)
        yellow.tap()
        XCTAssertTrue(app.buttons["More for this boulder"].waitForExistence(timeout: 5))
        keep(app, "\(name)-top")
        let comments = app.staticTexts["Comments"]
        scroll(to: comments, in: app, tries: 14)
        app.swipeUp(velocity: .slow)
        keep(app, "\(name)-middle")
        for _ in 0..<8 {
            app.swipeUp()
        }
        keep(app, "\(name)-end")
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

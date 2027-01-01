import XCTest

/// "Suggest a gym" and "Gym settings" (`-bwTabSamples gyms`, with `gymadmin` for an admin of the sample gym).
@MainActor
final class GymTeamUITests: XCTestCase {
    private static let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAGymIsSuggested() {
        suggest("suggest")
    }

    func testSuggestingWithTheLargestText() {
        suggest("suggest-largest", Self.largest)
    }

    func testAnAdminRunsTheGym() {
        let app = openSettings("gyms,gymadmin")
        XCTAssertTrue(app.staticTexts["Name and address"].waitForExistence(timeout: 5))
        keep(app, "settings-admin")
        keepDark(app, "settings-admin-dark")
        let remove = app.buttons["Remove Kim Vogel"]
        scroll(to: remove, in: app)
        keep(app, "settings-team")
        keepDark(app, "settings-team-dark")
        remove.tap()
        XCTAssertTrue(app.buttons["Remove"].waitForExistence(timeout: 5))
        keep(app, "settings-remove-question")
        app.buttons["Remove"].tap()
        XCTAssertTrue(app.staticTexts["Removed."].waitForExistence(timeout: 5))
        keep(app, "settings-removed")
    }

    func testAnAdminInvitesAndTakesBack() {
        let app = openSettings("gyms,gymadmin")
        let make = app.buttons["Make a link"]
        scroll(to: make, in: app, tries: 14)
        make.tap()
        let copy = app.buttons["Copy link"]
        XCTAssertTrue(copy.waitForExistence(timeout: 5))
        scroll(to: copy, in: app)
        keep(app, "invite-link")
        let back = app.buttons["Take back"].firstMatch
        scroll(to: back, in: app)
        back.tap()
        XCTAssertTrue(app.staticTexts["Its link stops working."].waitForExistence(timeout: 5))
        keep(app, "invite-take-back-question")
    }

    func testAnInvitationIsAnswered() {
        openInvitation("invitation")
    }

    func testAnInvitationWithTheLargestText() {
        openInvitation("invitation-largest", Self.largest)
    }

    private func openInvitation(_ name: String, _ more: [String] = []) {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "walls",
            "-bwWallFixtures", "YES", "-bwTabSamples", "gyms", "-bwOpenLink",
            "https://blocwerk.invalid/gyms/invitation#sample-that-opens-nothing",
        ] + more
        app.launch()
        XCTAssertTrue(app.staticTexts["Help run Boulder Gym?"].waitForExistence(timeout: 20))
        keep(app, name)
        keepDark(app, "\(name)-dark")
        let accept = app.buttons["Accept"]
        scroll(to: accept, in: app)
        keep(app, "\(name)-accept")
    }

    func testAReportIsKeptAndOneRemoved() {
        let app = openTeamPage("gym-reports", "gyms,gymadmin")
        XCTAssertTrue(app.staticTexts["Beta video"].waitForExistence(timeout: 5))
        keep(app, "reports")
        keepDark(app, "reports-dark")
        app.buttons["Keep it"].firstMatch.tap()
        let video = app.buttons["Delete video"]
        scroll(to: video, in: app)
        video.tap()
        XCTAssertTrue(app.staticTexts["Delete this video? It can't be brought back."].waitForExistence(timeout: 5))
        keep(app, "reports-delete-question")
    }

    func testReportsWithTheLargestText() {
        let app = openTeamPage("gym-reports", "gyms,gymadmin", Self.largest)
        keep(app, "reports-largest-top")
        for step in 1...3 {
            app.swipeUp()
            keep(app, "reports-largest-\(step)")
        }
    }

    func testSomebodyIsBarredFromAReport() {
        let app = openTeamPage("gym-reports", "gyms,gymadmin")
        let bar = app.buttons["Bar from this gym"].firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 5))
        scroll(to: bar, in: app)
        bar.tap()
        XCTAssertTrue(app.buttons["Bar"].waitForExistence(timeout: 5))
        keep(app, "bar-question")
        app.buttons["Bar"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 5))
        keep(app, "bar-done")
    }

    func testABarIsLifted() {
        let app = openSettings("gyms,gymadmin")
        let lift = app.buttons["Lift the bar"].firstMatch
        XCTAssertTrue(lift.waitForExistence(timeout: 5))
        scroll(to: lift, in: app, tries: 20)
        keep(app, "settings-barred")
        keepDark(app, "settings-barred-dark")
        lift.tap()
        keep(app, "settings-lift-question")
    }

    func testAModeratorLeaves() {
        let app = openSettings("gyms")
        let leave = app.buttons["Leave"]
        scroll(to: leave, in: app)
        XCTAssertFalse(app.staticTexts["Name and address"].exists)
        keep(app, "settings-moderator")
        leave.tap()
        keep(app, "settings-leave-question")
    }

    func testSettingsWithTheLargestText() {
        let app = openSettings("gyms,gymadmin", Self.largest)
        keep(app, "settings-largest-top")
        for step in 1...4 {
            app.swipeUp()
            keep(app, "settings-largest-\(step)")
        }
    }

    private func suggest(_ name: String, _ more: [String] = []) {
        let app = openGyms("gyms,suggestonly", role: "climber", more)
        let button = app.buttons["Suggest a gym"]
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        button.tap()
        let gym = app.textFields["Name"]
        XCTAssertTrue(gym.waitForExistence(timeout: 5))
        keep(app, "\(name)-empty")
        keepDark(app, "\(name)-empty-dark")
        fill(gym, "Blockhaus", in: app)
        fill(app.textFields["Town"], "Freiburg", in: app)
        fill(app.textFields["Why should we add it?"], "We climb there every week.", in: app)
        let go = app.buttons["Continue"]
        scroll(to: go, in: app)
        go.tap()
        let send = app.buttons["Send the suggestion"]
        XCTAssertTrue(send.waitForExistence(timeout: 5))
        scroll(to: send, in: app)
        keep(app, "\(name)-checked")
        send.tap()
        XCTAssertTrue(app.staticTexts["Suggestion sent."].waitForExistence(timeout: 5))
        let back = app.buttons["Take back Blockhaus"]
        scroll(to: back, in: app)
        keep(app, "\(name)-mine")
        keepDark(app, "\(name)-mine-dark")
    }

    private func fill(_ field: XCUIElement, _ text: String, in app: XCUIApplication) {
        scroll(to: field, in: app)
        field.tap()
        field.typeText(text)
    }

    private func openSettings(_ samples: String, _ more: [String] = []) -> XCUIApplication {
        openTeamPage("gym-settings", samples, more)
    }

    private func openTeamPage(_ button: String, _ samples: String, _ more: [String] = []) -> XCUIApplication {
        let app = openGyms(samples, role: "team", more)
        let gym = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Boulder Gym")).firstMatch
        XCTAssertTrue(gym.waitForExistence(timeout: 10))
        scroll(to: gym, in: app, tries: 14)
        gym.tap()
        app.turnGym(to: "Info")
        let page = app.buttons[button]
        XCTAssertTrue(page.waitForExistence(timeout: 10))
        scroll(to: page, in: app, tries: 25)
        page.tap()
        return app
    }

    private func openGyms(_ samples: String, role: String, _ more: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "walls",
            "-bwWallFixtures", "YES", "-bwTabSamples", samples, "-bwSectionRole", role,
        ] + more
        app.launch()
        XCTAssertTrue(app.buttons["Gyms"].waitForExistence(timeout: 20))
        app.buttons["Gyms"].tap()
        return app
    }

    private func scroll(to element: XCUIElement, in app: XCUIApplication, tries: Int = 8) {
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

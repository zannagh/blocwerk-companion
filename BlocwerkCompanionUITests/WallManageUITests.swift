import XCTest

/// Running a wall from its overview: the rows are there by role and lead to their pages. Keeps a picture of each.
@MainActor
final class WallManageUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testAnOwnerRunsTheWallFromTheOverview() {
        XCUIDevice.shared.appearance = .light
        let app = launch()
        XCTAssertTrue(app.staticTexts["Manage this wall"].waitForExistence(timeout: 60), "the overview has no card")
        for row in ["Wall Settings", "Panel photos", "3D scans"] {
            XCTAssertTrue(app.buttons[row].firstMatch.exists, "\(row) is missing")
        }
        scroll(app, to: app.buttons["Hold inventory"].firstMatch)
        keep("manage-owner-light", of: app)
        app.buttons["Wall Settings"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Wall Settings"].waitForExistence(timeout: 10))
    }

    func testAnOwnerFindsDeleteAtTheEndInTheDark() {
        XCUIDevice.shared.appearance = .dark
        let app = launch()
        XCTAssertTrue(app.staticTexts["Manage this wall"].waitForExistence(timeout: 60), "the overview has no card")
        let delete = app.buttons["Delete wall"].firstMatch
        scroll(app, to: delete)
        XCTAssertFalse(app.buttons["Leave wall"].exists)
        keep("manage-owner-end-dark", of: app)
        delete.tap()
        XCTAssertTrue(app.buttons["Delete this wall for good"].waitForExistence(timeout: 10))
    }

    func testTheRowsFitTheLargestText() {
        XCUIDevice.shared.appearance = .light
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        XCTAssertTrue(app.staticTexts["Manage this wall"].waitForExistence(timeout: 60), "the overview has no card")
        scroll(app, to: app.buttons["Panel photos"].firstMatch)
        keep("manage-owner-largest", of: app)
    }

    func testAPlainMemberOnlyLeaves() {
        XCUIDevice.shared.appearance = .light
        let app = launch(["-bwPlainMember", "YES"])
        let leave = app.buttons["Leave wall"].firstMatch
        XCTAssertTrue(leave.waitForExistence(timeout: 60), "the overview has no way to leave")
        XCTAssertFalse(app.staticTexts["Manage this wall"].exists)
        scroll(app, to: leave)
        keep("manage-member-light", of: app)
        leave.tap()
        XCTAssertTrue(app.staticTexts["Leave this wall"].waitForExistence(timeout: 10))
        keep("manage-member-leave-light", of: app)
    }

    func testLeavingAsksFirst() {
        let app = launch(["-bwPlainMember", "YES", "-bwOpenAdmin", "danger"])
        let page = app.staticTexts["Leave this wall"]
        XCTAssertTrue(page.waitForExistence(timeout: 60))
        let answer = app.buttons["Leave, keep my beta videos"].firstMatch
        XCTAssertFalse(answer.exists)
        app.buttons["Leave wall"].firstMatch.tap()
        XCTAssertTrue(answer.waitForExistence(timeout: 5), "nothing was asked")
        XCTAssertTrue(page.exists, "the wall was left before the answer")
        keep("leave-asks", of: app)
        answer.tap()
        XCTAssertTrue(page.waitForNonExistence(timeout: 10), "the answer does not leave the wall")
    }

    func testDeletingAsksForTheWallsName() {
        let app = launch(["-bwOpenAdmin", "danger"])
        let delete = app.buttons["Delete this wall for good"]
        XCTAssertTrue(delete.waitForExistence(timeout: 60))
        XCTAssertFalse(delete.isEnabled, "deletes without a question")
        let name = app.textFields.firstMatch
        name.tap()
        name.typeText("Wid")
        XCTAssertFalse(delete.isEnabled, "deletes with half the name")
        name.typeText("e")
        XCTAssertTrue(delete.isEnabled)
        keep("delete-asks", of: app)
        delete.tap()
        XCTAssertTrue(delete.waitForNonExistence(timeout: 10), "the name does not delete the wall")
    }

    private func scroll(_ app: XCUIApplication, to element: XCUIElement) {
        // Above the page dots, which cover the page's lower edge.
        let edge = app.frame.height * 0.82
        for _ in 0..<12 where !element.isHittable || element.frame.maxY > edge {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(element.isHittable, "not reachable by scrolling")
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
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a",
        ] + more
        app.launch()
        return app
    }
}

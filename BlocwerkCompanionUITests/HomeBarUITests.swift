import XCTest

/// The bottom bar's Home and Session items (`-bwTabSamples`) and "Choose your home wall".
@MainActor
final class HomeBarUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.appearance = .light
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testAHomeWallIsChosenAndHomeOpensItAgain() {
        let app = launch("none")
        let home = app.buttons["Home"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 20))
        keep(app, "bar-light")
        home.tap()
        let title = app.staticTexts["Choose your home wall"]
        XCTAssertTrue(title.waitForExistence(timeout: 10), "the chooser is not shown")
        XCTAssertTrue(home.isSelected)
        let wall = app.buttons["Gym Boulder Room"]
        XCTAssertTrue(wall.waitForExistence(timeout: 5))
        keep(app, "choose-light")
        wall.tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 10), "the wall did not open")
        XCTAssertTrue(app.staticTexts["Wide"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertTrue(home.isSelected)
        app.buttons["Browse"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["My Walls"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Browse"].firstMatch.isSelected)
        home.tap()
        XCTAssertTrue(app.staticTexts["My Walls"].waitForNonExistence(timeout: 10), "Home did not open the wall again")
        XCTAssertFalse(title.exists, "asked again")
        XCTAssertTrue(home.isSelected)
    }

    func testTheSessionHasHomesPlaceAndLeadsToItsWall() {
        let app = launch("session")
        let session = app.buttons["Session, active"].firstMatch
        XCTAssertTrue(session.waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["Home"].firstMatch.exists)
        XCTAssertEqual(session.frame.midX, app.frame.midX, accuracy: 2, "not in the centre")
        keep(app, "bar-session-light")
        session.tap()
        let go = app.buttons["Go to wall"]
        XCTAssertTrue(go.waitForExistence(timeout: 10))
        XCTAssertTrue(session.isSelected)
        keep(app, "session-page")
        go.tap()
        XCTAssertTrue(go.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Browse"].firstMatch.isSelected, "nothing is highlighted")
    }

    func testTheBarsInTheDark() {
        XCUIDevice.shared.appearance = .dark
        let app = launch("none")
        XCTAssertTrue(app.buttons["Home"].firstMatch.waitForExistence(timeout: 20))
        keep(app, "bar-dark")
        app.buttons["Home"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Gym Boulder Room"].waitForExistence(timeout: 10))
        keep(app, "choose-dark")
        app.terminate()
        let live = launch("session")
        XCTAssertTrue(live.buttons["Session, active"].firstMatch.waitForExistence(timeout: 20))
        keep(live, "bar-session-dark")
    }

    func testTheChooserWithTheLargestText() {
        let app = launch("none", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let home = app.buttons["Home"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 20))
        home.tap()
        XCTAssertTrue(app.staticTexts["Choose your home wall"].waitForExistence(timeout: 10))
        keep(app, "choose-largest")
        let wall = app.buttons["Gym Boulder Room"]
        for _ in 0..<4 where !wall.isHittable {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(wall.isHittable)
        keep(app, "choose-largest-walls")
    }

    func testTheProfileCard() {
        let app = launch("none", ["-bwInitialTab", "profile", "-bwProfileSection", "app"])
        XCTAssertTrue(app.staticTexts["Home in the bar below opens it with one tap."].waitForExistence(timeout: 20))
        keep(app, "profile-card")
    }

    private func launch(_ samples: String, _ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwProfileFixtures", "YES", "-bwTabSamples", samples, "-tabBarCollapsed", "NO",
        ] + more
        app.launch()
        return app
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

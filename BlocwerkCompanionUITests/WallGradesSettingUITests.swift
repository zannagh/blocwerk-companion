import XCTest

/// "Allow grades in between" on Wall Settings, for a moderator (the only card) and an admin. Sample data, no server.
/// Keeps a picture of each in both looks.
@MainActor
final class WallGradesSettingUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAModeratorChangesTheGradesOnly() {
        let app = launch(["-bwModerator", "YES"])
        turnOn(app, picture: "grades-moderator")
        XCTAssertTrue(app.staticTexts["Only the wall's admins can change its other settings."].exists)
        XCTAssertFalse(app.staticTexts["Update mode"].exists)
        XCTAssertFalse(app.staticTexts["Kiosk tablet"].exists)
    }

    func testAnAdminFindsItAmongTheOthers() {
        let app = launch([])
        turnOn(app, picture: "grades-admin")
        XCTAssertFalse(app.staticTexts["Only the wall's admins can change its other settings."].exists)
    }

    private func launch(_ more: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "settings",
        ] + more
        app.launch()
        XCTAssertTrue(app.staticTexts["Wall Settings"].firstMatch.waitForExistence(timeout: 60))
        return app
    }

    private func turnOn(_ app: XCUIApplication, picture name: String) {
        let allow = app.switches["Allow grades in between"].firstMatch
        _ = allow.waitForExistence(timeout: 10)
        for _ in 0..<25 where !(allow.exists && allow.isHittable && allow.frame.maxY < app.frame.maxY - 250) {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(allow.exists, "the switch is missing")
        XCTAssertEqual(allow.value as? String, "0")
        allow.switches.firstMatch.exists ? allow.switches.firstMatch.tap() : allow.tap()
        let isOn = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == '1'"), object: allow)
        XCTAssertEqual(XCTWaiter.wait(for: [isOn], timeout: 10), .completed, "the switch did not stay on")
        for (suffix, look) in [("light", XCUIDevice.Appearance.light), ("dark", .dark)] {
            XCUIDevice.shared.appearance = look
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            let picture = XCTAttachment(screenshot: app.screenshot())
            picture.name = "\(name)-\(suffix)"
            picture.lifetime = .keepAlways
            add(picture)
        }
        XCUIDevice.shared.appearance = .light
    }
}

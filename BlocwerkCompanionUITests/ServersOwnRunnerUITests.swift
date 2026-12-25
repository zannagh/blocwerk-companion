import XCTest

/// The switch that keeps the server's own runner away from a wall. Sample data, no server. Keeps a picture in both looks.
@MainActor
final class ServersOwnRunnerUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testTheSwitchIsKept() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "settings", "-bwOpenRunners", "YES",
        ]
        app.launch()
        XCTAssertTrue(app.staticTexts["Wall Settings"].firstMatch.waitForExistence(timeout: 60))
        let own = app.switches["Never use this server's own runner for this wall"].firstMatch
        for _ in 0..<25 where !(own.exists && own.isHittable && own.frame.maxY < app.frame.maxY - 250) {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(own.exists, "the switch is missing")
        XCTAssertEqual(own.value as? String, "0")
        own.switches.firstMatch.exists ? own.switches.firstMatch.tap() : own.tap()
        let isOn = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == '1'"), object: own)
        XCTAssertEqual(XCTWaiter.wait(for: [isOn], timeout: 10), .completed, "the switch did not stay on")
        for (suffix, look) in [("light", XCUIDevice.Appearance.light), ("dark", .dark)] {
            XCUIDevice.shared.appearance = look
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            let picture = XCTAttachment(screenshot: app.screenshot())
            picture.name = "own-runner-\(suffix)"
            picture.lifetime = .keepAlways
            add(picture)
        }
        XCUIDevice.shared.appearance = .light
    }
}

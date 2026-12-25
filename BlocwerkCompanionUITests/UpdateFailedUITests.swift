import XCTest

/// A panel update that failed: the overview says so and offers the ways on, and the panel photos no longer say "Sent".
/// Sample data, no server. Keeps a picture of each step.
@MainActor
final class UpdateFailedUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testTheOverviewSaysItAndPutsItAway() {
        let app = launch(["-bwWallPage", "overview"])
        let title = app.staticTexts["The wall update failed"].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 60))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label ENDSWITH 'The wall is unchanged.'")).firstMatch.exists)
        keepBoth("overview", of: app)
        app.buttons["Try again"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Panel photos"].firstMatch.waitForExistence(timeout: 20), "it does not lead to the photos")
        app.terminate()
        app.launch()
        let away = app.buttons["Put away"].firstMatch
        XCTAssertTrue(away.waitForExistence(timeout: 60))
        away.tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 10), "it was not put away")
    }

    func testThePhotosNoLongerSaySent() {
        let app = launch(["-bwOpenAdmin", "panels", "-bwPanelSample", "list"])
        let send = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Send ' AND label ENDSWITH 'photos'")).firstMatch
        XCTAssertTrue(send.waitForExistence(timeout: 60))
        for _ in 0..<10 where !(send.isHittable && send.isEnabled && send.frame.maxY < app.frame.maxY - 200) {
            app.swipeUp(velocity: .slow)
        }
        send.tap()
        let sure = app.buttons["Send"].firstMatch
        XCTAssertTrue(sure.waitForExistence(timeout: 5))
        sure.tap()
        let failed = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'The wall update failed.'")).firstMatch
        XCTAssertTrue(failed.waitForExistence(timeout: 20), "the failure is not said")
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Sent '")).firstMatch.exists)
        XCTAssertTrue(send.exists, "the photos cannot be sent again")
        keepBoth("photos", of: app)
    }

    private func keepBoth(_ name: String, of app: XCUIApplication) {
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

    private func launch(_ more: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwUpdateFails", "YES",
        ] + more
        app.launch()
        return app
    }
}

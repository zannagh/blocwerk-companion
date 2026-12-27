import XCTest

/// "Change day or length" on the Logging page of a past session: the button under "Finish logging", the sheet, the pill
/// with Undo; light, dark and at the largest text. Sample data (`-bwTabSamples gyms,logging`), no server.
@MainActor
final class ChangeSessionTimeUITests: XCTestCase {
    private let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.appearance = .light
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testTheDayIsChangedAndChangedBack() {
        walk(openPage(), "change-light")
    }

    func testTheSheetInTheDarkTheme() {
        XCUIDevice.shared.appearance = .dark
        walk(openPage(), "change-dark")
    }

    func testTheSheetWithTheLargestText() {
        walk(openPage(largest), "change-largest")
    }

    private func walk(_ app: XCUIApplication, _ name: String) {
        let finish = app.buttons["Finish logging"]
        let change = app.buttons["Change day or length"]
        XCTAssertTrue(change.waitForExistence(timeout: 5))
        if name != "change-largest" {
            XCTAssertTrue(finish.isHittable, "Finish logging is below the edge")
            XCTAssertTrue(change.isHittable)
        }
        XCTAssertGreaterThanOrEqual(change.frame.height.rounded(), 44)
        keep(app, "\(name)-page")
        for _ in 0..<4 where !change.isHittable {
            app.swipeUp()
        }
        change.tap()
        XCTAssertTrue(app.staticTexts["Change day or length"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Cancel"].exists)
        XCTAssertTrue(app.buttons["Move"].exists)
        keep(app, "\(name)-sheet")
        // A different length than the session has (1.5 h), so the picture shows the page changing.
        app.buttons["2 h"].tap()
        app.buttons["Move"].tap()
        let moved = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Moved to '")).firstMatch
        XCTAssertTrue(moved.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Move"].waitForNonExistence(timeout: 5), "the sheet stayed")
        keep(app, "\(name)-moved")
        app.buttons["Undo"].tap()
        XCTAssertTrue(app.staticTexts["Moved back."].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Undo"].exists)
        keep(app, "\(name)-back")
    }

    private func openPage(_ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "activity",
            "-bwActivityFixtures", "YES", "-bwTabSamples", "gyms,logging",
        ] + more
        app.launch()
        let tab = app.buttons["Logging"].firstMatch
        XCTAssertTrue(tab.waitForExistence(timeout: 20))
        tab.tap()
        XCTAssertTrue(app.staticTexts["WHAT YOU TICKED"].waitForExistence(timeout: 5))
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

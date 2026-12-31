import XCTest

/// The hold scan on the Tools page: only where it can run, and in plain words why not elsewhere (the simulator has no
/// LiDAR scanner).
@MainActor
final class HoldScanUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testTheScanOpensFromToolsAndSaysWhyItCannotStart() {
        let app = launch(["-bwHoldScan", "YES"])
        let row = app.buttons["Scan a hold"]
        XCTAssertTrue(row.waitForExistence(timeout: 20))
        row.tap()

        let words = app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'needs the LiDAR scanner'")).firstMatch
        XCTAssertTrue(words.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Loose on a table"].exists)
    }

    func testAnIPhoneThatCannotScanHasNoEntry() {
        let app = launch([])
        XCTAssertTrue(app.buttons["Wall scan"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["Scan a hold"].exists)
    }

    private func launch(_ more: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "tools",
        ] + more
        app.launch()
        return app
    }
}

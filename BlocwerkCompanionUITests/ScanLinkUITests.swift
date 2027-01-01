import XCTest

/// Linking a finished scan to a hold, on the debug sample: one scan, one wall, nothing sent.
final class ScanLinkUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testAScanIsLinkedToAHoldOfASetAndUnlinked() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "tools",
            "-bwHoldScan", "YES", "-bwScanLinkSample", "YES",
        ]
        app.launch()
        tap(app.buttons["Scan a hold"])
        tap(app.buttons.containing(NSPredicate(format: "label CONTAINS 'Blue crimp'")).firstMatch)
        tap(app.buttons["Link to a hold"])

        let crimp = app.buttons.containing(NSPredicate(format: "label CONTAINS 'Big Jug'")).firstMatch
        XCTAssertTrue(crimp.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Next"].isEnabled)
        tap(crimp)
        tap(app.buttons["Next"])

        XCTAssertTrue(app.staticTexts["Which one of the set?"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.containing(
            NSPredicate(format: "label CONTAINS 'Everyone who can see The Attic'")).firstMatch.exists)
        XCTAssertFalse(app.buttons["Link"].isEnabled)
        // The spinner goes once the model is there.
        XCTAssertTrue(app.descendants(matching: .any)["Model of the hold"].waitForExistence(timeout: 20))
        tap(app.buttons["Hold 2/3"])
        XCTAssertTrue(app.buttons["Hold 2/3"].isSelected)
        XCTAssertTrue(app.buttons["Link"].isEnabled)
        tap(app.buttons["Link"])

        let linked = app.staticTexts["Linked to Big Jug, 2/3, on The Attic"]
        XCTAssertTrue(linked.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Link again"].exists)
        tap(app.buttons["Unlink"])
        XCTAssertTrue(app.buttons["Link to a hold"].waitForExistence(timeout: 5))
        XCTAssertFalse(linked.exists)
    }

    @MainActor
    private func tap(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 20))
        element.tap()
    }
}

import XCTest

/// "Styles and hold types" on Wall Settings: add a style, hide it, meet a refusal. Sample data, no server.
@MainActor
final class WallCatalogUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAStyleIsAddedAndHidden() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "settings",
        ]
        app.launch()
        let row = app.buttons["Boulder styles"].firstMatch
        _ = app.staticTexts["Wall Settings"].firstMatch.waitForExistence(timeout: 60)
        for _ in 0..<25 where !(row.exists && row.isHittable) {
            app.swipeUp()
        }
        row.tap()
        let new = app.textFields["New style name"]
        XCTAssertTrue(new.waitForExistence(timeout: 10))
        new.tap()
        new.typeText("Roof")
        app.buttons["Add style"].tap()
        let refusal = app.staticTexts["There is already a style called Roof."]
        XCTAssertTrue(refusal.waitForExistence(timeout: 10))
        let seen = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in refusal.isHittable && new.isHittable }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [seen], timeout: 5), .completed, "the keyboard hides the refusal or its field")
        new.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4) + "Slab")
        app.buttons["Add style"].tap()
        let hide = app.buttons["Hide Slab"]
        XCTAssertTrue(hide.waitForExistence(timeout: 10))
        hide.tap()
        XCTAssertTrue(app.buttons["Show Slab"].waitForExistence(timeout: 10))
        let name = app.textFields["Name of Slab"]
        name.tap()
        name.typeText(XCUIKeyboardKey.delete.rawValue + "te\n")
        XCTAssertTrue(app.textFields["Name of Slate"].waitForExistence(timeout: 10), "Return did not save the name")
        let slate = app.textFields["Name of Slate"]
        slate.tap()
        slate.typeText("s")
        app.buttons["Back"].firstMatch.tap()
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        XCTAssertTrue(app.textFields["Name of Slates"].waitForExistence(timeout: 10), "Back did not save the name")
    }
}

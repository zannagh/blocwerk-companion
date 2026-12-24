import XCTest

/// The picked hold's card in the hold editor: "Keep" for a proposed colour, and what it says of a changed hold. Keeps a
/// picture of each step.
@MainActor
final class HoldCardUITests: XCTestCase {
    private static let largestText = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAProposedColourIsKeptAndThatIsUndone() {
        keepAndUndo(launch(), "card")
    }

    func testTheLargestText() {
        keepAndUndo(launch(Self.largestText), "card-largest")
    }

    func testTheCardSaysThatTheHoldWasChanged() {
        lookAtChanged(launch(), "card")
    }

    func testTheCardSaysThatTheHoldWasChangedInTheLargestText() {
        lookAtChanged(launch(Self.largestText), "card-largest")
    }

    /// Marked as changed before; "Changed" says it again, with the next save.
    private func lookAtChanged(_ app: XCUIApplication, _ name: String) {
        app.buttons["Changes since the last update"].firstMatch.tap()
        for _ in 0..<3 {
            app.buttons["Next hold"].tap()
        }
        XCTAssertTrue(line("Marked as changed", in: app).waitForExistence(timeout: 5), "the card does not say it")
        keep("\(name)-marked", of: app)
        app.buttons["Changed"].firstMatch.tap()
        XCTAssertTrue(line("Changed on save", in: app).waitForExistence(timeout: 5), "the mark is not told")
        keep("\(name)-on-save", of: app)
    }

    /// The card reads its name and its line as one.
    private func line(_ words: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'hand hold' AND label CONTAINS %@", words)).firstMatch
    }

    private func keepAndUndo(_ app: XCUIApplication, _ name: String) {
        // The walk's first hold is a new one, with a proposed colour.
        app.buttons["Changes since the last update"].firstMatch.tap()
        app.buttons["Next hold"].tap()
        let button = app.buttons["Keep proposed colour"]
        XCTAssertTrue(button.waitForExistence(timeout: 5), "the card has no Keep")
        keep("\(name)-proposed", of: app)
        button.tap()
        XCTAssertTrue(button.waitForNonExistence(timeout: 5), "the colour is still proposed")
        keep("\(name)-kept", of: app)
        app.buttons["Undo"].firstMatch.tap()
        XCTAssertTrue(button.waitForExistence(timeout: 5), "undo did not bring the proposal back")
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
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES", "-bwHoldChanges", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "holds",
        ] + more
        app.launch()
        XCTAssertTrue(app.buttons["Changes since the last update"].firstMatch.waitForExistence(timeout: 60), "the editor did not show")
        return app
    }
}

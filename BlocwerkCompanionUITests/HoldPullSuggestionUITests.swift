import XCTest

/// The "Pull" tool with pull directions a model suggests (`-bwPullSuggestions`): all of them, one hold's, and what is left
/// after it was kept. Keeps a picture of each step.
@MainActor
final class HoldPullSuggestionUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testSuggestionsAreKeptAndRemoved() {
        let app = launch()
        let keepSure = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Keep' AND label CONTAINS ' sure one'")).firstMatch
        XCTAssertTrue(keepSure.waitForExistence(timeout: 10), "the row offers no suggestions")
        settle()
        keep("suggested-all", of: app)
        let hold = chooseSuggested(in: app)
        keep("suggested-chosen", of: app)
        app.buttons["Keep the suggested direction"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Save 1 change"].waitForExistence(timeout: 5), "keeping it changed nothing")
        XCTAssertFalse(app.buttons["Remove the suggestion"].exists)
        keep("suggested-kept", of: app)
        app.buttons["Undo"].firstMatch.tap()
        app.coordinate(withNormalizedOffset: hold).tap()
        let remove = app.buttons["Remove the suggestion"].firstMatch
        XCTAssertTrue(remove.waitForExistence(timeout: 5), "undo did not bring the suggestion back")
        remove.tap()
        XCTAssertTrue(app.buttons["Save 1 change"].waitForExistence(timeout: 5), "removing it changed nothing")
        XCTAssertFalse(app.buttons["Keep the suggested direction"].exists)
        app.buttons["Let go of this hold"].firstMatch.tap()
        keepSure.tap()
        XCTAssertTrue(keepSure.waitForNonExistence(timeout: 5), "sure ones are left")
        settle()
        keep("suggested-sure-kept", of: app)
    }

    /// Taps over the photo until a hold with a suggestion that can be kept is chosen; says where.
    private func chooseSuggested(in app: XCUIApplication) -> CGVector {
        let keep = app.buttons["Keep the suggested direction"].firstMatch
        let done = app.buttons["Let go of this hold"].firstMatch
        for spot in 0..<60 {
            let place = CGVector(dx: 0.15 + 0.08 * Double(spot % 10), dy: 0.3 + 0.06 * Double(spot / 10))
            app.coordinate(withNormalizedOffset: place).tap()
            if keep.waitForExistence(timeout: 0.4) {
                return place
            }
            if done.exists {
                done.tap()
            }
        }
        XCTFail("no hold with a suggestion was found")
        return .zero
    }

    private func settle() {
        RunLoop.current.run(until: Date().addingTimeInterval(1))
    }

    private func keep(_ name: String, of app: XCUIApplication) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwPullSuggestions", "YES", "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a",
            "-bwOpenAdmin", "holds",
        ]
        app.launch()
        let mark = app.buttons["Mark"].firstMatch
        XCTAssertTrue(mark.waitForExistence(timeout: 60), "the editor did not show")
        mark.tap()
        mark.tap()
        let pull = app.buttons["Pull"].firstMatch
        XCTAssertTrue(pull.waitForExistence(timeout: 5), "no Pull tool")
        pull.tap()
        return app
    }
}

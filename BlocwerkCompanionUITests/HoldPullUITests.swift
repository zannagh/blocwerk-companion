import XCTest

/// The hold editor gives a hold its pull direction and clears it, and takes back a "Changed" mark. Keeps a picture of each
/// step.
@MainActor
final class HoldPullUITests: XCTestCase {
    private let plain = CGVector(dx: 0.622, dy: 0.364)
    /// Hold 45 of the sample wall, which was read as changed.
    private let changed = CGVector(dx: 0.622, dy: 0.584)

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAPullIsSetByADragAndCleared() {
        let app = launch()
        showPulls(in: app)
        pick(plain, in: app)
        app.buttons["More"].firstMatch.tap()
        let clear = app.buttons["Clear pull direction"].firstMatch
        // The sample's hold may have one already.
        if reach(clear, in: app).waitForExistence(timeout: 3) {
            clear.tap()
        }
        let set = app.buttons["Set pull direction"].firstMatch
        XCTAssertTrue(reach(set, in: app).waitForExistence(timeout: 5), "the card has no pull direction")
        keep("pull-rows", of: app)
        set.tap()
        let prompt = app.staticTexts["Drag from the hold the way it is pulled."].firstMatch
        XCTAssertTrue(prompt.waitForExistence(timeout: 5), "nothing asks for the drag")
        XCTAssertTrue(app.buttons["Pulled down, a jug"].exists, "there are no straight ways")
        keep("pull-prompt", of: app)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.3))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.45)))
        XCTAssertTrue(prompt.waitForNonExistence(timeout: 5), "the drag set nothing")
        XCTAssertTrue(reach(clear, in: app).waitForExistence(timeout: 5), "the card does not say that it is set")
        keep("pull-set", of: app)
        clear.tap()
        XCTAssertTrue(set.waitForExistence(timeout: 5), "it is not cleared")
        keep("pull-cleared", of: app)
    }

    func testAChangedMarkIsTakenBack() {
        let app = launch()
        pick(changed, in: app)
        let button = app.buttons["Changed"].firstMatch
        XCTAssertTrue(button.isSelected, "the mark that was read does not show")
        keep("mark-read", of: app)
        button.tap()
        let line = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "The mark is taken back")).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 5), "the card does not say it")
        XCTAssertFalse(button.isSelected, "the button stays pressed")
        XCTAssertTrue(app.buttons["Save 1 change"].exists, "it is no change")
        keep("mark-taken-back", of: app)
        button.tap()
        XCTAssertTrue(line.waitForNonExistence(timeout: 5), "another press does not keep the mark")
        XCTAssertTrue(button.isSelected, "the mark does not show again")
    }

    /// The layer "Pull directions", so that the pictures have the arrow.
    private func showPulls(in app: XCUIApplication) {
        app.buttons["Layers and highlights"].firstMatch.tap()
        let pulls = app.switches["Pull directions"].firstMatch
        app.swipeUp()
        XCTAssertTrue(pulls.waitForExistence(timeout: 5), "there is no switch for the pull directions")
        pulls.tap()
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(pulls.waitForNonExistence(timeout: 5), "the sheet stays")
    }

    private func pick(_ spot: CGVector, in app: XCUIApplication) {
        app.coordinate(withNormalizedOffset: spot).tap()
        XCTAssertTrue(app.buttons["Let go of this hold"].waitForExistence(timeout: 5), "no hold is picked")
    }

    /// The card scrolls: its lower rows may be out of sight.
    private func reach(_ element: XCUIElement, in app: XCUIApplication) -> XCUIElement {
        for _ in 0..<5 where !(element.exists && element.isHittable) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65)))
        }
        return element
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
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES", "-bwHoldChanges", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "holds",
        ]
        app.launch()
        XCTAssertTrue(app.buttons["Layers and highlights"].firstMatch.waitForExistence(timeout: 60), "the editor did not show")
        return app
    }
}

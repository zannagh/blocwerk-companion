import XCTest

/// "Sits on" in the hold editor: asked for in the card's fields, answered with a tap on the photo. Keeps a picture of each
/// step.
@MainActor
final class HoldBaseUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAHoldIsPutOnAnotherOneAndTakenOff() {
        putAndTakeOff([], "base")
    }

    func testInTheLargestText() {
        putAndTakeOff(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"], "base-largest")
    }

    /// The hold in the middle of the stage is put on the one below it, and that one is dragged.
    func testWhatSitsOnAHoldMovesWithIt() {
        let app = launch([])
        app.buttons["Layers and highlights"].firstMatch.tap()
        let usage = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Usage,")).firstMatch
        XCTAssertTrue(usage.waitForExistence(timeout: 10), "the sheet did not show")
        usage.tap()
        XCTAssertTrue(app.buttons["Next hold"].waitForExistence(timeout: 5), "the highlight did not show")
        app.buttons["Next hold"].tap()
        app.buttons["More"].firstMatch.tap()
        show(app.buttons["Put on another hold"], in: app)
        app.buttons["Put on another hold"].tap()
        XCTAssertTrue(app.staticTexts["Tap the hold it sits on."].waitForExistence(timeout: 5), "the editor does not ask for the hold")
        keep("pile-asked", of: app)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.631)).tap()
        XCTAssertTrue(line("Sits on", in: app).waitForExistence(timeout: 5), "the card does not say what the hold sits on")
        keep("pile-put", of: app)
        app.buttons["Let go of this hold"].tap()
        keep("pile-let-go", of: app)
        let below = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.466))
        below.tap()
        XCTAssertTrue(app.buttons["Let go of this hold"].waitForExistence(timeout: 5), "the lower hold is not picked")
        keep("pile-lower-picked", of: app)
        XCTAssertTrue(save(1, in: app).exists, "only the hold that was put on another one is changed so far")
        // The photo went on a little when the hold was picked.
        let picked = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.476))
        let aside = app.coordinate(withNormalizedOffset: CGVector(dx: 0.65, dy: 0.52))
        picked.press(forDuration: 0.1, thenDragTo: aside, withVelocity: .slow, thenHoldForDuration: 2)
        XCTAssertTrue(save(2, in: app).waitForExistence(timeout: 5), "the drag did not move the lower hold")
        keep("pile-dragged", of: app)
        app.buttons["Undo"].firstMatch.tap()
        keep("pile-undone", of: app)
    }

    private func save(_ count: Int, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Save' AND label CONTAINS %@", " \(count) ")).firstMatch
    }

    private func putAndTakeOff(_ more: [String], _ name: String) {
        let app = launch(more)
        // The walk's first step picks a hold without aiming at one.
        app.buttons["Layers and highlights"].firstMatch.tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Changes,")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Next hold"].waitForExistence(timeout: 5), "the highlight did not show")
        app.buttons["Next hold"].tap()
        XCTAssertTrue(app.buttons["Let go of this hold"].waitForExistence(timeout: 5), "no hold is picked")
        show(app.buttons["More"].firstMatch, in: app)
        app.buttons["More"].firstMatch.tap()
        show(app.buttons["Put on another hold"], in: app)
        keep("\(name)-fields", of: app)
        app.buttons["Put on another hold"].tap()
        let prompt = app.staticTexts["Tap the hold it sits on."]
        XCTAssertTrue(prompt.waitForExistence(timeout: 5), "the editor does not ask for the hold")
        keep("\(name)-asked", of: app)
        // The photo came close to the picked hold: the others are beside the stage.
        app.buttons["Whole photo"].tap()
        tapHolds(until: prompt, in: app)
        XCTAssertTrue(line("Sits on", in: app).waitForExistence(timeout: 5), "the card does not say what the hold sits on")
        keep("\(name)-put", of: app)
        show(app.buttons["Not on a hold"], in: app)
        app.buttons["Not on a hold"].tap()
        XCTAssertTrue(app.buttons["Not on a hold"].waitForNonExistence(timeout: 5), "the hold is still on the other one")
    }

    /// Taps over the photo until one of them met a hold and the question is gone.
    private func tapHolds(until prompt: XCUIElement, in app: XCUIApplication) {
        let photo = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Panel photo'")).firstMatch
        for y in [0.35, 0.45, 0.55, 0.3] {
            for x in [0.3, 0.5, 0.7, 0.2, 0.4, 0.6] where prompt.exists {
                photo.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap()
                // Two quick taps beside the holds would zoom.
                _ = prompt.waitForNonExistence(timeout: 0.6)
            }
        }
        XCTAssertFalse(prompt.exists, "no tap met a hold")
    }

    /// The card scrolls when the photo leaves it little room.
    private func show(_ button: XCUIElement, in app: XCUIApplication) {
        // A row of the card that is out of sight does not exist yet.
        _ = button.waitForExistence(timeout: 2)
        for _ in 0..<12 where !button.exists || !button.isHittable {
            let card = app.scrollViews.containing(.button, identifier: "Let go of this hold").firstMatch
            card.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(button.exists && button.isHittable, "\(button) cannot be reached")
    }

    /// The card reads its name and its line as one.
    private func line(_ words: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'hold' AND label CONTAINS %@", words)).firstMatch
    }

    private func keep(_ name: String, of app: XCUIApplication) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }

    private func launch(_ more: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES", "-bwHoldChanges", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "holds",
        ] + more
        app.launch()
        XCTAssertTrue(app.buttons["Layers and highlights"].firstMatch.waitForExistence(timeout: 60), "the editor did not show")
        return app
    }
}

import XCTest

/// What the hold editor's Add and Copy tools offer in their row, and the boulders under "More". Keeps a picture of each
/// step.
@MainActor
final class HoldOptionsUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testANewHoldGetsWhatWasChosen() {
        let app = launch()
        app.buttons["Add"].firstMatch.tap()
        let material = app.buttons["Material of the new hold"].firstMatch
        XCTAssertTrue(material.waitForExistence(timeout: 5), "the Add tool offers no material")
        keep("add-start", of: app)
        reach(material, in: app)
        XCTAssertEqual(material.value as? String, "PU")
        keep("add-row-end", of: app)
        material.tap()
        let wood = app.buttons["Wood"].firstMatch
        XCTAssertTrue(wood.waitForExistence(timeout: 5), "the menu did not open")
        keep("add-material", of: app)
        wood.tap()
        let colour = app.buttons["Colour of the new hold"].firstMatch
        XCTAssertTrue(colour.waitForExistence(timeout: 5))
        XCTAssertNotEqual(colour.value as? String, "No colour", "a wooden hold has no wood tone")
        // Beside the holds of the sample wall.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.42, dy: 0.42)).tap()
        XCTAssertTrue(app.buttons["Save 1 change"].waitForExistence(timeout: 5), "no hold was added")
        keep("add-placed", of: app)
        let kickboard = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'New hold on the kickboard'")).firstMatch
        reach(kickboard, in: app)
        kickboard.tap()
        XCTAssertEqual(kickboard.value as? String, "On")
        // The tick fades in.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        keep("add-kickboard", of: app)
    }

    func testWhatIsCopiedCanBeChosen() {
        let app = launch()
        app.buttons["Colour"].firstMatch.tap()
        app.buttons["Colour"].firstMatch.tap()
        let copy = app.buttons["Copy look"].firstMatch
        XCTAssertTrue(copy.waitForExistence(timeout: 5), "no Copy tool")
        copy.tap()
        let menu = app.buttons["What to copy"].firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 5), "the Copy tool offers no ticks")
        XCTAssertEqual(menu.value as? String, "colour, grip type")
        keep("copy-start", of: app)
        menu.tap()
        let size = app.buttons["Size"].firstMatch
        XCTAssertTrue(size.waitForExistence(timeout: 5), "the menu did not open")
        size.tap()
        keep("copy-menu", of: app)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap()
        XCTAssertTrue(size.waitForNonExistence(timeout: 5), "the menu stays")
        XCTAssertEqual(menu.value as? String, "size, colour, grip type")
        keep("copy-ticked", of: app)
    }

    func testTheCardListsTheBoulders() {
        let app = launch()
        app.buttons["Layers and highlights"].firstMatch.tap()
        let usage = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Usage,")).firstMatch
        XCTAssertTrue(usage.waitForExistence(timeout: 10), "the sheet did not show")
        usage.tap()
        let next = app.buttons["Next hold"]
        XCTAssertTrue(next.waitForExistence(timeout: 5), "the highlight did not show")
        next.tap()
        next.tap()
        let line = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'hand hold' AND label CONTAINS 'Virtual'"))
        XCTAssertTrue(line.firstMatch.waitForExistence(timeout: 5), "the card does not say that the hold is virtual")
        keep("card-virtual", of: app)
        app.buttons["More"].firstMatch.tap()
        let list = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Boulders' AND label CONTAINS 'Boulder 2'")).firstMatch
        let card = app.scrollViews.containing(.button, identifier: "Let go of this hold").firstMatch
        for _ in 0..<8 where !(list.exists && list.isHittable) {
            card.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(list.exists, "the card does not name the boulders")
        keep("card-boulders", of: app)
        app.buttons["Let go of this hold"].tap()
        app.buttons["Stop highlighting"].firstMatch.tap()
        keep("virtual-dashes", of: app)
    }

    /// The row scrolls sideways.
    private func reach(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<5 where element.frame.maxX > app.frame.maxX {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.857))
            start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.857)))
        }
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

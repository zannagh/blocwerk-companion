import XCTest

/// The hold editor gives a hold its product through the search sheet. Keeps a picture of the list and of the card.
@MainActor
final class HoldProductUITests: XCTestCase {
    private let plain = CGVector(dx: 0.622, dy: 0.364)

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAProductIsSetThroughTheSheetAndUndone() {
        let app = launch()
        app.coordinate(withNormalizedOffset: plain).tap()
        XCTAssertTrue(app.buttons["Let go of this hold"].waitForExistence(timeout: 5), "no hold is picked")
        app.buttons["More"].firstMatch.tap()
        let set = app.buttons["Set product"].firstMatch
        for _ in 0..<5 where !(set.exists && set.isHittable) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65)))
        }
        XCTAssertTrue(set.waitForExistence(timeout: 5), "the card has no product")
        set.tap()
        let maker = app.buttons["EuroHolds"].firstMatch
        XCTAssertTrue(maker.waitForExistence(timeout: 5), "the sheet lists no manufacturer")
        maker.tap()
        let jug = app.buttons["Big Jug"].firstMatch
        XCTAssertTrue(jug.waitForExistence(timeout: 5), "the sheet lists no product")
        keep("product-list", of: app)
        jug.tap()
        let named = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "EuroHolds · Big Jug"))
        XCTAssertTrue(named.firstMatch.waitForExistence(timeout: 5), "the card does not name the product")
        keep("product-card", of: app)
        app.buttons["Undo"].firstMatch.tap()
        XCTAssertTrue(set.waitForExistence(timeout: 5), "it is not undone")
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

import XCTest

/// The hold editor on the sample training photo: a hold not checked yet gets a name and a material, that is undone and
/// redone, saved, and the page is back. Keeps a picture of each step.
@MainActor
final class TrainingHoldEditorUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAHoldIsNamedSavedAndThePageShowsAgain() {
        let app = openProject()
        let show = app.buttons["Show them"]
        for _ in 0..<6 where !(show.exists && show.isHittable) {
            app.swipeUp()
        }
        XCTAssertTrue(app.buttons["Edit the holds"].exists, "the page does not offer the editor")
        keep("training-page", of: app)

        show.tap()
        let next = app.buttons["Next hold"]
        XCTAssertTrue(next.waitForExistence(timeout: 20), "the editor did not open with the highlight")
        keep("training-not-checked", of: app)
        next.tap()
        let more = app.buttons["More"].firstMatch
        XCTAssertTrue(more.waitForExistence(timeout: 5), "no card for the picked hold")
        keep("training-card", of: app)

        nameAndMaterial(more, in: app)
        app.buttons["Undo"].firstMatch.tap()
        app.buttons["Redo"].firstMatch.tap()
        keep("training-edited", of: app)

        app.buttons["Save 1 change"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Saved"].waitForExistence(timeout: 10), "the change was not saved")
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Edit the holds"].waitForExistence(timeout: 10), "the page is not back")
        keep("training-page-after", of: app)
    }

    private func nameAndMaterial(_ more: XCUIElement, in app: XCUIApplication) {
        more.tap()
        let field = app.textFields["Name"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the card has no name field")
        field.tap()
        field.typeText("Arete\n")
        let material = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Material'")).firstMatch
        for _ in 0..<4 where !(material.exists && material.isHittable) {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
            start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)))
        }
        material.tap()
        app.buttons["DualTex"].firstMatch.tap()
    }

    private func openProject() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "tools",
            "-bwOpenTool", "wall-training", "-bwTrainingSample", "YES",
        ]
        app.launch()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Sample wall'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 60), "the sample project is not listed")
        row.tap()
        return app
    }

    private func keep(_ name: String, of app: XCUIApplication) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

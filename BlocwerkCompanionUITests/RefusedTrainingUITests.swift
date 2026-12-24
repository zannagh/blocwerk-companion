import XCTest

/// The Activity page with a training session the instance refused (`-bwRefusedTraining`): the card, and its two ways out.
/// Keeps a picture of each step.
@MainActor
final class RefusedTrainingUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testTheCardSaysWhichSessionAndDiscardAsksFirst() {
        XCUIDevice.shared.appearance = .light
        let app = launch()
        XCTAssertTrue(card(in: app).label.contains("(3 sets)"))
        keep("refused-light", of: app)
        app.buttons["Discard"].firstMatch.tap()
        let question = app.staticTexts["Throw this session away?"]
        XCTAssertTrue(question.waitForExistence(timeout: 5), "the question did not show")
        keep("refused-question", of: app)
        let answers = app.buttons.matching(identifier: "Discard").allElementsBoundByIndex.filter(\.isHittable)
        answers.max { $0.frame.minY < $1.frame.minY }?.tap()
        XCTAssertTrue(card(in: app).waitForNonExistence(timeout: 5), "the card did not go")
    }

    func testTryAgainTakesTheCardAway() {
        XCUIDevice.shared.appearance = .dark
        let app = launch()
        keep("refused-dark", of: app)
        app.buttons["Try again"].tap()
        XCTAssertTrue(card(in: app).waitForNonExistence(timeout: 5), "the card did not go")
    }

    func testTheCardWithTheLargestText() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        keep("refused-largest", of: app)
        app.swipeUp()
        XCTAssertTrue(app.buttons["Discard"].firstMatch.isHittable)
        keep("refused-largest-buttons", of: app)
    }

    private func card(in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "was not accepted")).firstMatch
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
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "activity", "-bwAuthStub", "signedIn",
            "-bwActivityFixtures", "YES", "-bwRefusedTraining", "YES",
        ] + more
        app.launch()
        XCTAssertTrue(card(in: app).waitForExistence(timeout: 60), "the card did not show")
        return app
    }
}

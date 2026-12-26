import XCTest

/// Cards that are not there until something was read: each is reached as a person does, never by a launch argument.
@MainActor
final class HiddenCardsUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testWallTrainingIsReachedByItsCardOnTheToolsPage() {
        let app = launch(["-bwTrainingSample", "YES"])
        app.buttons["Tools"].firstMatch.tap()
        let card = app.buttons["Label photos to train the hold detector"]
        XCTAssertTrue(card.waitForExistence(timeout: 10), "the Tools page does not offer Wall Training")
        keep("tools-card", of: app)
        card.tap()
        let project = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Sample wall'")).firstMatch
        XCTAssertTrue(project.waitForExistence(timeout: 10), "the card does not lead to the projects")
    }

    func testOnlyATrainingSessionOfAnEarlierSignInIsAskedAbout() {
        let app = launch(["-bwWallFixtures", "YES", "-bwUnclearTraining", "YES"])
        XCTAssertTrue(app.staticTexts["Are these yours?"].waitForExistence(timeout: 10), "nobody is asked whose the session is")
        keep("unclear-training", of: app)
        app.buttons["Send as mine"].tap()
        XCTAssertTrue(app.staticTexts["Are these yours?"].waitForNonExistence(timeout: 5), "the card did not go")
    }

    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "walls",
        ] + arguments
        app.launch()
        XCTAssertTrue(app.buttons["Tools"].firstMatch.waitForExistence(timeout: 60), "the app did not start")
        return app
    }

    private func keep(_ name: String, of app: XCUIApplication) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

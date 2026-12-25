import XCTest

/// After an applied update the overview lists the boulders it put in the archive, and "Review now" opens the setter form.
/// Sample data, no server. Keeps pictures.
@MainActor
final class ArchivedByUpdateUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testReviewNowOpensTheBoulder() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["4 boulders went to the archive"].waitForExistence(timeout: 60))
        XCTAssertFalse(app.staticTexts["Warm-up"].exists, "more than three are listed at once")
        keep("archived", of: app)
        keepDark("archived", of: app)
        app.buttons["Show all 4"].tap()
        XCTAssertTrue(app.staticTexts["Warm-up"].waitForExistence(timeout: 5))
        keep("archived-all", of: app)
        app.buttons["Review Crimp City now"].tap()
        XCTAssertTrue(app.staticTexts["Revise Boulder"].waitForExistence(timeout: 10), "the setter form did not open")
        keep("review", of: app)
    }

    func testTheListWithTheLargestText() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let review = app.buttons["Review Crimp City now"]
        XCTAssertTrue(review.waitForExistence(timeout: 60))
        for _ in 0..<6 where !review.isHittable {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertGreaterThanOrEqual(review.frame.minY, app.staticTexts["Crimp City"].frame.maxY)
        keep("archived-largest", of: app)
    }

    /// The same page in dark, for its picture.
    private func keepDark(_ name: String, of app: XCUIApplication) {
        XCUIDevice.shared.appearance = .dark
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        keep(name + "-dark", of: app)
        XCUIDevice.shared.appearance = .light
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
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwUpdateDone", "YES",
        ] + more
        app.launch()
        return app
    }
}

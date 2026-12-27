import XCTest

/// An activity row on the list page: the session's stars, and the effort with its word, as the web writes them.
@MainActor
final class ActivityRowMarksUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testARowShowsItsStarsAndTheEffortWord() {
        let app = launch([])
        let rated = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Rated 4 of 5'")).firstMatch
        XCTAssertTrue(rated.waitForExistence(timeout: 20), "the stars are missing")
        XCTAssertTrue(rated.label.contains("Effort 7 of 10, Hard"), "the effort word is missing: \(rated.label)")
        let count = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '9 activities in the last'")).firstMatch
        XCTAssertTrue(count.exists, "the count line is missing")
        keep(app, "row-marks")
    }

    func testRowMarksAtLargestTextAndDark() {
        for (look, args) in [("largest", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]), ("dark", [])] {
            XCUIDevice.shared.appearance = look == "dark" ? .dark : .light
            let app = launch(args)
            XCTAssertTrue(app.staticTexts["All activities"].waitForExistence(timeout: 20))
            keep(app, "row-marks-\(look)")
            app.terminate()
        }
        XCUIDevice.shared.appearance = .light
    }

    private func launch(_ more: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "activity",
            "-bwActivityFixtures", "YES", "-bwActivityPage", "list",
        ] + more
        app.launch()
        return app
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

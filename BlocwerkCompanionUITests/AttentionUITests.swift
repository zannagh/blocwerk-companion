import XCTest

/// "Needs your attention" on invented entries (`-bwAttention`): the row on Profile, the page, an answer, and an
/// instance without the page, with a picture of each step.
@MainActor
final class AttentionUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testTheRowThePageAndAnAnswer() {
        XCUIDevice.shared.appearance = .light
        walk(launch("full"), "attention")
    }

    func testInTheDarkInTheLargestText() {
        XCUIDevice.shared.appearance = .dark
        walk(
            launch("full", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]),
            "attention-dark-largest")
    }

    func testNothingWaits() {
        let app = launch("empty")
        open(app)
        XCTAssertTrue(app.staticTexts["Nothing waits for you"].firstMatch.waitForExistence(timeout: 10))
        keep("attention-empty", of: app)
    }

    func testMoreReportsThanAreListed() {
        let app = launch("many")
        XCTAssertTrue(row(app).waitForExistence(timeout: 30))
        keep("attention-many-profile", of: app)
        open(app)
        keep("attention-many", of: app)
    }

    func testAnOlderInstanceShowsNeitherRowNorCount() {
        let app = launch("old")
        XCTAssertTrue(app.staticTexts["Profile"].firstMatch.waitForExistence(timeout: 30))
        XCTAssertFalse(row(app).waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", "waiting")).firstMatch.exists)
        keep("attention-old-profile", of: app)
    }

    private func walk(_ app: XCUIApplication, _ name: String) {
        XCTAssertTrue(row(app).waitForExistence(timeout: 30), "no row")
        keep(name + "-profile", of: app)
        open(app)
        keep(name + "-page", of: app)
        for step in 1...6 {
            app.swipeUp(velocity: .slow)
            keep("\(name)-page-\(step)", of: app)
        }
        let keepGrade = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Keep ")).firstMatch
        for _ in 0..<12 where !(keepGrade.exists && keepGrade.isHittable) {
            app.swipeDown(velocity: .slow)
        }
        XCTAssertTrue(keepGrade.isHittable, "no answer to the disputed grade")
        keep(name + "-before-answer", of: app)
        keepGrade.tap()
        XCTAssertTrue(keepGrade.waitForNonExistence(timeout: 10), "the answered entry stays")
        keep(name + "-answered", of: app)
    }

    private func row(_ app: XCUIApplication) -> XCUIElement {
        app.buttons["attentionRow"].firstMatch
    }

    private func open(_ app: XCUIApplication) {
        XCTAssertTrue(row(app).waitForExistence(timeout: 30), "no row")
        row(app).tap()
        XCTAssertTrue(app.staticTexts["Needs your attention"].firstMatch.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1)
    }

    private func keep(_ name: String, of app: XCUIApplication) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }

    private func launch(_ sample: String, _ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwProfileFixtures", "YES", "-bwInitialTab", "profile", "-tabBarCollapsed", "NO", "-bwAttention", sample,
        ] + more
        app.launch()
        return app
    }
}

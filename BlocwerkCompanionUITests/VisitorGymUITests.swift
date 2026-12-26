import XCTest

/// The gyms for somebody signed out (`-bwTabSamples visitorgyms`).
@MainActor
final class VisitorGymUITests: XCTestCase {
    private static let gym = "https://blocwerk.invalid/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001"
    /// The first boulder of the sample map's first section.
    private static let boulder = "6b1b0c2e-2222-4a6f-9c11-000000d00000"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testFromTheListToABoulder() {
        let app = launch()
        openGym(in: app)
        keep(app, "visitor-map")

        app.buttons["List"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Mushroom")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Show on the map"].waitForExistence(timeout: 5))
        keep(app, "visitor-section-open")
        app.buttons["Show on the map"].tap()
        keep(app, "visitor-section-dots")

        app.buttons["Open its page"].tap()
        XCTAssertTrue(app.buttons["Sign in to log"].waitForExistence(timeout: 5))
        keep(app, "visitor-section-page")
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Green")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "no boulder to open")
        row.tap()
        XCTAssertTrue(app.buttons["Sign in to log this boulder"].waitForExistence(timeout: 5))
        keep(app, "visitor-boulder")

        app.buttons["Sign in to log this boulder"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForNonExistence(timeout: 5), "the sheet is still up")
        keep(app, "visitor-sign-in")
    }

    func testALinkToABoulderLeadsOnToItsSection() {
        let app = launch(["-bwOpenLink", "\(Self.gym)/boulders/\(Self.boulder)"])
        XCTAssertTrue(app.buttons["Sign in to log this boulder"].waitForExistence(timeout: 20))
        keep(app, "visitor-linked-boulder")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Sawtooth")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Sign in to log"].waitForExistence(timeout: 5))
        keep(app, "visitor-linked-section")
    }

    func testDark() {
        XCUIDevice.shared.appearance = .dark
        let app = launch()
        openGym(in: app, named: "visitor-dark-list")
        keep(app, "visitor-dark-map")
    }

    func testTheLargestText() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        openGym(in: app, named: "visitor-largest-list")
        keep(app, "visitor-largest-gym")
    }

    private func launch(_ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwDemoStub", "YES",
            "-bwTabSamples", "visitorgyms",
        ] + more
        app.launch()
        return app
    }

    /// The gyms stand at the end of the demo wall's list.
    private func openGym(in app: XCUIApplication, named picture: String = "visitor-list") {
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Boulder Gym")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 20), "the gyms did not come up")
        for _ in 0..<8 where !row.isHittable {
            app.swipeUp()
        }
        keep(app, picture)
        row.tap()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 5), "the gym did not open")
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

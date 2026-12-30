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

        app.turnGym(to: "Sections")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Mushroom")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Show on the map"].waitForExistence(timeout: 5))
        keep(app, "visitor-section-open")
        app.buttons["Show on the map"].tap()
        keep(app, "visitor-section-dots")

        app.buttons["gym-card-name"].tap()
        XCTAssertTrue(app.buttons["Sign in to log"].waitForExistence(timeout: 5))
        keep(app, "visitor-section-page")
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Green")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "no boulder to open")
        row.tap()
        XCTAssertTrue(app.buttons["Send"].waitForExistence(timeout: 5), "no buttons for the visitor")
        keep(app, "visitor-boulder")
    }

    /// Without an account the map zooms and moves as the signed-in one does, and a button brings the whole floor back.
    func testAVisitorZoomsAndMovesTheMap() {
        let app = launch()
        openGym(in: app)
        let map = app.descendants(matching: .any)["gym-map"]
        XCTAssertTrue(map.waitForExistence(timeout: 10), "no map for a visitor")
        XCTAssertFalse(app.buttons["Show the whole floor"].exists)
        keep(app, "visitor-zoom-0-whole")

        map.pinch(withScale: 3, velocity: 3)
        XCTAssertTrue(app.buttons["Show the whole floor"].waitForExistence(timeout: 5), "the pinch did not zoom")
        keep(app, "visitor-zoom-1-pinched")

        map.swipeLeft(velocity: .slow)
        XCTAssertTrue(app.buttons["Show the whole floor"].exists, "the drag moved the page instead of the map")
        keep(app, "visitor-zoom-2-dragged")

        app.buttons["Show the whole floor"].tap()
        XCTAssertTrue(app.buttons["Show the whole floor"].waitForNonExistence(timeout: 5))
        keep(app, "visitor-zoom-3-back")
    }

    /// A visitor's whole floor has the pills with the number of boulders and a dot for each; zoomed in the dots are large.
    func testAVisitorsFloorHasPillsAndDots() {
        let app = launch()
        openGym(in: app)
        let map = app.descendants(matching: .any)["gym-map"]
        XCTAssertTrue(map.waitForExistence(timeout: 10), "no map for a visitor")
        var seen = [keep(app, "visitor-pills-0-whole-floor")]
        map.pinch(withScale: 1.5, velocity: 1)
        XCTAssertTrue(app.buttons["Show the whole floor"].waitForExistence(timeout: 5), "the pinch did not zoom")
        seen.append(keep(app, "visitor-pills-1-halfway"))
        map.pinch(withScale: 2.5, velocity: 2)
        seen.append(keep(app, "visitor-pills-2-zoomed-in"))
        for (before, after) in zip(seen, seen.dropFirst()) {
            XCTAssertNotEqual(before, after, "a zoom left the picture as it was")
        }
    }

    func testAVisitorsPillsInDarkAndAtTheLargestText() {
        XCUIDevice.shared.appearance = .dark
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        openGym(in: app, named: "visitor-dark-largest-list")
        let map = app.descendants(matching: .any)["gym-map"]
        XCTAssertTrue(map.waitForExistence(timeout: 10), "no map for a visitor")
        let whole = keep(app, "visitor-pills-dark-largest-whole-floor")
        map.pinch(withScale: 1.5, velocity: 1)
        XCTAssertNotEqual(whole, keep(app, "visitor-pills-dark-largest-halfway"), "a zoom left the picture as it was")
    }

    func testALinkToABoulderLeadsOnToItsSection() {
        let app = launch(["-bwOpenLink", "\(Self.gym)/boulders/\(Self.boulder)"])
        XCTAssertTrue(app.buttons["Send"].waitForExistence(timeout: 20))
        keep(app, "visitor-linked-boulder")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Sawtooth")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Sign in to log"].waitForExistence(timeout: 5))
        keep(app, "visitor-linked-section")
    }

    func testAVisitorsTapShowsThePill() {
        let app = launch(["-bwOpenLink", "\(Self.gym)/boulders/\(Self.boulder)"])
        let send = app.buttons["Send"]
        XCTAssertTrue(send.waitForExistence(timeout: 20))
        send.tap()
        let pill = app.staticTexts["visitor-pill"]
        XCTAssertTrue(pill.waitForExistence(timeout: 5), "no pill")
        XCTAssertEqual(pill.label, "Create an account or sign in to log this climb.")
        keep(app, "visitor-pill")
        app.buttons["Close"].tap()
        XCTAssertTrue(pill.waitForNonExistence(timeout: 5), "the pill stayed")

        let star = app.buttons["3 stars"]
        reach(star, in: app)
        star.tap()
        XCTAssertTrue(pill.waitForExistence(timeout: 5), "no pill for a star")
        XCTAssertEqual(pill.label, "Create an account or sign in to rate this boulder.")
        app.buttons["visitor-pill-sign-in"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForNonExistence(timeout: 5), "the sheet is still up")
        keep(app, "visitor-sign-in")
    }

    func testThePillAtTheLargestText() {
        let app = launch([
            "-bwOpenLink", "\(Self.gym)/boulders/\(Self.boulder)",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ])
        let send = app.buttons["Send"]
        XCTAssertTrue(send.waitForExistence(timeout: 20))
        reach(send, in: app)
        send.tap()
        XCTAssertTrue(app.staticTexts["visitor-pill"].waitForExistence(timeout: 5), "no pill")
        XCTAssertTrue(app.buttons["visitor-pill-sign-in"].isHittable, "no way to sign in")
        XCTAssertTrue(app.buttons["Close"].isHittable, "no way to close")
        keep(app, "visitor-pill-largest")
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

    private func reach(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<8 where !element.isHittable {
            app.swipeUp(velocity: .slow)
        }
    }

    /// Keeps a picture and gives its bytes, to see that two of them differ.
    @discardableResult
    private func keep(_ app: XCUIApplication, _ name: String) -> Data {
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        let screenshot = XCUIScreen.main.screenshot()
        let picture = XCTAttachment(screenshot: screenshot)
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
        return screenshot.pngRepresentation
    }
}

import XCTest

/// Stars on gyms and the filter left on a gym's map (`-bwTabSamples gyms,map` with `stars`, `keptfilter`, `stalefilter` or
/// `oldserver`). Look at the pictures.
@MainActor
final class GymKeptUITests: XCTestCase {
    private static let gym = "https://blocwerk.invalid/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001"
    private static let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    // MARK: The gym browser

    func testTheBrowserListsTheStarredFirstAndAStarMovesAGym() {
        let app = launch("gyms,stars")
        openGyms(in: app)
        XCTAssertTrue(app.staticTexts["Favourites"].exists && app.staticTexts["Other gyms"].exists)
        XCTAssertTrue(star("Blockhaus", in: app).isSelected && !star("Boulder Gym", in: app).isSelected)
        keep(app, "list-light")
        star("Boulder Gym", in: app).tap()
        XCTAssertTrue(star("Boulder Gym", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Other gyms"].waitForNonExistence(timeout: 5), "both are favourites now")
        XCTAssertTrue(star("Boulder Gym", in: app).isSelected)
        keep(app, "list-both-starred")
        star("Blockhaus", in: app).tap()
        star("Boulder Gym", in: app).tap()
        XCTAssertTrue(app.staticTexts["Favourites"].waitForNonExistence(timeout: 5))
        XCTAssertFalse(star("Boulder Gym", in: app).isSelected)
    }

    func testTheBrowserInDarkAndWithTheLargestText() {
        XCUIDevice.shared.appearance = .dark
        var app = launch("gyms,stars")
        openGyms(in: app)
        keep(app, "list-dark")
        app.terminate()
        XCUIDevice.shared.appearance = .light
        app = launch("gyms,stars", Self.largest)
        openGyms(in: app)
        keep(app, "list-largest")
        let blockhaus = star("Blockhaus", in: app)
        for _ in 0..<4 where !blockhaus.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(blockhaus.isHittable && blockhaus.frame.height >= 44, "the star stays reachable at 44 pt")
        keep(app, "list-largest-star")
    }

    func testAnOlderInstanceShowsNoStars() {
        let app = launch("gyms,oldserver")
        openGyms(in: app)
        XCTAssertFalse(star("Boulder Gym", in: app).exists)
        XCTAssertFalse(app.staticTexts["Favourites"].exists)
        keep(app, "list-older")
    }

    // MARK: A gym's page

    func testTheStarOnTheGymsPageComesOnAndGoesOff() {
        let app = launchMap("gyms,map")
        let star = app.buttons["Favourite: Boulder Gym"]
        XCTAssertTrue(star.waitForExistence(timeout: 20) && !star.isSelected)
        keep(app, "page-off-light")
        star.tap()
        XCTAssertTrue(app.buttons["Favourite: Boulder Gym"].isSelected)
        keep(app, "page-on-light")
        app.buttons["Favourite: Boulder Gym"].tap()
        XCTAssertFalse(app.buttons["Favourite: Boulder Gym"].isSelected)
    }

    func testThePageStarInDarkAndWithTheLargestText() {
        XCUIDevice.shared.appearance = .dark
        var app = launchMap("gyms,map")
        app.buttons["Favourite: Boulder Gym"].tap()
        keep(app, "page-on-dark")
        app.terminate()
        XCUIDevice.shared.appearance = .light
        app = launchMap("gyms,map", Self.largest)
        XCTAssertTrue(app.buttons["Favourite: Boulder Gym"].waitForExistence(timeout: 20))
        keep(app, "page-largest")
    }

    func testAnOlderInstanceShowsNoStarOnThePage() {
        let app = launchMap("gyms,map,oldserver")
        XCTAssertTrue(app.buttons["Filter"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["Favourite: Boulder Gym"].exists)
    }

    // MARK: The filter left on the map

    func testTheFilterLeftOnTheMapShowsAndTheFiltersClearTakesItAway() {
        let app = launchMap("gyms,map,keptfilter")
        let filter = app.buttons["Filter"]
        XCTAssertTrue(filter.waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["Ground floor, 1 match"].waitForExistence(timeout: 5), "the kept filter is not on the map")
        XCTAssertTrue(filter.isSelected)
        XCTAssertFalse(app.buttons["Clear filter"].exists, "nothing is gone: no line about it")
        keep(app, "filter-kept-light")
        filter.tap()
        let clear = app.buttons["Clear"]
        XCTAssertTrue(clear.waitForExistence(timeout: 5), "the filter has no Clear")
        clear.tap()
        app.buttons.matching(NSPredicate(format: "label MATCHES %@", "Show [0-9]+ boulders?")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Ground floor, 1 match"].waitForNonExistence(timeout: 5), "the filter is still on")
        XCTAssertFalse(filter.isSelected)
    }

    func testTheKeptFilterInDarkAndWithTheLargestText() {
        XCUIDevice.shared.appearance = .dark
        var app = launchMap("gyms,map,keptfilter")
        XCTAssertTrue(app.buttons["Filter"].waitForExistence(timeout: 20))
        keep(app, "filter-kept-dark")
        app.terminate()
        XCUIDevice.shared.appearance = .light
        app = launchMap("gyms,map,keptfilter", Self.largest)
        XCTAssertTrue(app.buttons["Filter"].waitForExistence(timeout: 20))
        keep(app, "filter-kept-largest")
    }

    func testAKeptFilterWithAColourThatIsGoneSaysSoAndClearsWithOneTap() {
        let app = launchMap("gyms,map,stalefilter")
        let clear = app.buttons["Clear filter"]
        XCTAssertTrue(clear.waitForExistence(timeout: 20), "the stale filter was left out without a word")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "no longer fits this gym")).firstMatch.exists)
        keep(app, "filter-stale-light")
        clear.tap()
        XCTAssertTrue(clear.waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Filter"].isSelected)
    }

    func testTheStaleFilterLineInDarkAndWithTheLargestText() {
        XCUIDevice.shared.appearance = .dark
        var app = launchMap("gyms,map,stalefilter")
        XCTAssertTrue(app.buttons["Clear filter"].waitForExistence(timeout: 20))
        keep(app, "filter-stale-dark")
        app.terminate()
        XCUIDevice.shared.appearance = .light
        app = launchMap("gyms,map,stalefilter", Self.largest)
        XCTAssertTrue(app.buttons["Clear filter"].waitForExistence(timeout: 20))
        keep(app, "filter-stale-largest")
    }

    /// An older instance: the filter is kept on this iPhone, and is there when the gym is opened again.
    func testAnOlderInstanceKeepsTheFilterOnThisIPhone() {
        let app = launch("gyms,map,oldserver")
        openGyms(in: app)
        gymRow(in: app).tap()
        XCTAssertTrue(app.buttons["Filter"].waitForExistence(timeout: 10))
        app.buttons["Filter"].tap()
        let red = app.buttons["Red"]
        XCTAssertTrue(red.waitForExistence(timeout: 5))
        red.tap()
        app.buttons["Close the filter"].tap()
        // The memory waits for the picking to rest.
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5))
        edge.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
        XCTAssertTrue(gymRow(in: app).waitForExistence(timeout: 10), "did not go back to the gyms")
        gymRow(in: app).tap()
        XCTAssertTrue(app.buttons["Filter"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Filter"].isSelected, "the filter was not kept on this iPhone")
        keep(app, "filter-older")
    }

    // MARK: Helpers

    private func launch(_ samples: String, _ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "walls",
            "-bwWallFixtures", "YES", "-bwTabSamples", samples,
        ] + more
        app.launch()
        return app
    }

    private func launchMap(_ samples: String, _ more: [String] = []) -> XCUIApplication {
        launch(samples, ["-bwOpenLink", Self.gym] + more)
    }

    private func openGyms(in app: XCUIApplication) {
        let gyms = app.buttons["Gyms"]
        XCTAssertTrue(gyms.waitForExistence(timeout: 20))
        gyms.tap()
        XCTAssertTrue(app.staticTexts["Boulder Gym"].waitForExistence(timeout: 5))
    }

    private func gymRow(in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Boulder Gym")).firstMatch
    }

    private func star(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons["Favourite: \(name)"]
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

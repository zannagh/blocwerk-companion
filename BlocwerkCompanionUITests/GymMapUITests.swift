import XCTest

/// A gym's page with its published map (`-bwTabSamples gyms,map`).
@MainActor
final class GymMapUITests: XCTestCase {
    private static let gym = "https://blocwerk.invalid/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
        XCUIDevice.shared.orientation = .portrait
    }

    func testASectionOpensByATapAndClosesAgain() {
        let app = launch()
        XCTAssertFalse(app.buttons["Show more or less"].exists, "a panel lies over the map")
        keep(app, "map-first")

        tapMushroom(in: app)
        XCTAssertTrue(app.buttons["Close Mushroom"].waitForExistence(timeout: 5), "the section did not open")
        XCTAssertEqual(app.buttons["gym-card-name"].label, "Mushroom")
        XCTAssertTrue(app.buttons["Show the whole floor"].isHittable)
        keep(app, "map-section")

        app.buttons["Close Mushroom"].tap()
        XCTAssertTrue(app.buttons["Show more or less"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Show the whole floor"].waitForNonExistence(timeout: 5))
    }

    /// A dot of the open section opens its boulder in the panel, with the buttons that log it; the map stays. Look at the pictures.
    func testATappedBoulderOpensInThePanelAndIsLoggedThere() {
        let app = launch()
        tapMushroom(in: app)
        XCTAssertTrue(app.buttons["Close Mushroom"].waitForExistence(timeout: 5), "the section did not open")
        let map = map(in: app)
        let found = tapDotSearch(map, app)
        XCTAssertTrue(found, "no dot of Mushroom opened in the panel")
        keep(app, "boulder-panel")
        XCTAssertTrue(app.staticTexts["Drag up to open"].exists)
        app.buttons["Send"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Send logged"].waitForExistence(timeout: 5))
        keep(app, "boulder-panel-logged")
        // The first log asks once whether to turn on notices, as on a boulder's page.
        if app.buttons["Not now"].waitForExistence(timeout: 3) {
            app.buttons["Not now"].tap()
        }
        let closes = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Close '")).firstMatch
        closes.tap()
        XCTAssertTrue(app.buttons["Close Mushroom"].waitForExistence(timeout: 5), "closing did not go back to the section")
        XCTAssertTrue(map.exists)
        // Not sent yet, it stands in the section's list too.
        XCTAssertTrue(
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Green' AND label CONTAINS 'Send'")).firstMatch.exists)
        keep(app, "boulder-panel-closed")
        XCUIDevice.shared.appearance = .dark
        keep(app, "boulder-panel-closed-dark")
    }

    /// Taps on and near the open section, which stands in the middle above the panel, until a boulder's panel opens. A tap
    /// beside the section closes it, and one on the panel opens a boulder's page.
    private func tapDotSearch(_ map: XCUIElement, _ app: XCUIApplication) -> Bool {
        for row in [0.19, 0.17, 0.21, 0.23, 0.25, 0.27, 0.3, 0.34] {
            for column in [0.46, 0.44, 0.48, 0.42, 0.5] {
                map.coordinate(withNormalizedOffset: CGVector(dx: column, dy: row)).tap()
                if app.staticTexts["Drag up to open"].waitForExistence(timeout: 0.6) {
                    return true
                }
            }
        }
        return false
    }

    func testTheMapZoomsMovesAndComesBack() {
        let app = launch()
        let map = map(in: app)
        map.pinch(withScale: 3, velocity: 3)
        keep(app, "map-zoomed")
        map.swipeLeft(velocity: .slow)
        keep(app, "map-moved")
        app.buttons["Show the whole floor"].tap()
        XCTAssertTrue(app.buttons["Show the whole floor"].waitForNonExistence(timeout: 5))
        // While the whole floor shows, one finger turns the page.
        map.swipeRight()
        XCTAssertTrue(app.buttons["gym-page-info"].wait(for: \.isSelected, toEqual: true, timeout: 5), "the page did not turn")
        app.turnGym(to: "Map")
        XCTAssertFalse(app.buttons["Show the whole floor"].exists, "the swipe moved the floor")
        map.pinch(withScale: 2, velocity: 2)
        map.swipeRight()
        XCTAssertTrue(app.buttons["Show the whole floor"].waitForExistence(timeout: 5), "the drag left the page")
        XCTAssertTrue(app.buttons["gym-page-map"].isSelected, "the drag turned the page")
        swipeBack(in: app)
        XCTAssertTrue(map.waitForNonExistence(timeout: 5), "the swipe from the edge does not go back")
    }

    /// Pinched out as far as it goes, the floor stands in the part the panel leaves; look at the picture.
    func testPinchedOutTheFloorStaysAboveThePanel() {
        let app = launch()
        let map = map(in: app)
        map.pinch(withScale: 0.5, velocity: -1)
        XCTAssertTrue(map.exists)
        keep(app, "pinched-out")
        map.swipeDown()
        keep(app, "pinched-out-dragged-down")
    }

    /// A tall floor (the ground floor) zoomed in and pulled far down, and a wide one (upstairs) pinched out and pulled
    /// far down: neither lies under the panel. Look at the pictures.
    func testATallAndAWideFloorStayAbovethePanel() {
        let app = launch()
        let map = map(in: app)
        map.pinch(withScale: 2.5, velocity: 2)
        for _ in 0..<3 {
            map.swipeDown(velocity: .fast)
        }
        keep(app, "tall-zoomed-in-pulled-down")
        app.buttons["Show the whole floor"].tap()
        app.buttons["Upstairs"].tap()
        XCTAssertTrue(map.waitForExistence(timeout: 5))
        map.pinch(withScale: 0.5, velocity: -1)
        for _ in 0..<2 {
            map.swipeDown(velocity: .fast)
        }
        keep(app, "wide-pinched-out-pulled-down")
        map.pinch(withScale: 2.5, velocity: 2)
        for _ in 0..<3 {
            map.swipeDown(velocity: .fast)
        }
        keep(app, "wide-zoomed-in-pulled-down")
    }

    /// The whole floor has the names alone; the dots come as one zooms in, and grow. Look at the pictures.
    func testDotsComeAndGrowOnTheWayIn() {
        let app = launch()
        let map = map(in: app)
        var seen = [keep(app, "dots-0-whole-floor")]
        map.pinch(withScale: 1.5, velocity: 1)
        XCTAssertTrue(app.buttons["Show the whole floor"].waitForExistence(timeout: 5), "the first pinch did not zoom")
        seen.append(keep(app, "dots-1-halfway"))
        map.pinch(withScale: 2.5, velocity: 2)
        seen.append(keep(app, "dots-2-zoomed-in"))
        // Each picture is another one: the dots grow and the floor comes closer.
        for (before, after) in zip(seen, seen.dropFirst()) {
            XCTAssertNotEqual(before, after, "a zoom left the picture as it was")
        }
        app.buttons["Show the whole floor"].tap()
        XCTAssertTrue(app.buttons["Show the whole floor"].waitForNonExistence(timeout: 5))
    }

    func testDotsOnTheWholeFloorInDark() {
        XCUIDevice.shared.appearance = .dark
        let app = launch()
        keep(app, "dots-dark-whole-floor")
        map(in: app).pinch(withScale: 1.5, velocity: 1)
        keep(app, "dots-dark-halfway")
    }

    /// A section's name stands in a pill with its number under it; the pills fade as one zooms in and the dots take over.
    func testPillsShowOnTheWholeFloorAndFadeOnTheWayIn() {
        let app = launch()
        let map = map(in: app)
        var seen = [keep(app, "pills-0-whole-floor")]
        map.pinch(withScale: 1.5, velocity: 1)
        XCTAssertTrue(app.buttons["Show the whole floor"].waitForExistence(timeout: 5), "the first pinch did not zoom")
        seen.append(keep(app, "pills-1-halfway"))
        map.pinch(withScale: 2.5, velocity: 2)
        seen.append(keep(app, "pills-2-zoomed-in"))
        for (before, after) in zip(seen, seen.dropFirst()) {
            XCTAssertNotEqual(before, after, "a zoom left the picture as it was")
        }
    }

    func testPillsInDarkAndAtTheLargestText() {
        XCUIDevice.shared.appearance = .dark
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let whole = keep(app, "pills-dark-largest-whole-floor")
        map(in: app).pinch(withScale: 1.5, velocity: 1)
        XCTAssertNotEqual(whole, keep(app, "pills-dark-largest-halfway"), "a zoom left the picture as it was")
    }

    func testThePanelsHeightsAndABouldersWayBack() {
        let app = launch()
        tapMushroom(in: app)
        let grip = app.buttons["Show more or less"]
        XCTAssertTrue(grip.waitForExistence(timeout: 5))
        keep(app, "panel-half")
        grip.tap()
        keep(app, "panel-full")
        grip.tap()

        let boulder = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Green")).firstMatch
        XCTAssertTrue(boulder.waitForExistence(timeout: 5))
        boulder.tap()
        XCTAssertTrue(grip.waitForNonExistence(timeout: 5))
        keep(app, "boulder-page")
        swipeBack(in: app)
        XCTAssertTrue(app.buttons["Close Mushroom"].waitForExistence(timeout: 5), "its section is not open any more")

        // Dragged down it goes.
        let head = app.buttons["gym-card-name"]
        head.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.95)))
        XCTAssertTrue(grip.waitForNonExistence(timeout: 5), "the panel stayed")
    }

    func testTheFilterLeavesWhatMatches() {
        let app = launch()
        app.buttons["Filter"].tap()
        let red = app.buttons["Red"]
        XCTAssertTrue(red.waitForExistence(timeout: 5))
        keep(app, "filter-open")
        red.tap()
        keep(app, "filter-picked")
        app.buttons.matching(NSPredicate(format: "label MATCHES %@", "Show [0-9]+ boulders?")).firstMatch.tap()
        let filter = app.buttons["Filter"]
        XCTAssertTrue(filter.waitForExistence(timeout: 5))
        XCTAssertTrue(filter.isSelected)
        keep(app, "filter-map")
        app.turnGym(to: "Sections")
        keep(app, "filter-list")
        app.turnGym(to: "Map")
        filter.tap()
        app.buttons["Clear"].tap()
        app.buttons["Close the filter"].tap()
        XCTAssertTrue(filter.waitForExistence(timeout: 5))
        XCTAssertFalse(filter.isSelected)
    }

    func testTheListAndTheSecondFloor() {
        let app = launch()
        app.turnGym(to: "Sections")
        keep(app, "list")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Mushroom")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Show on the map"].waitForExistence(timeout: 5))
        keep(app, "list-section")
        app.buttons["Show on the map"].tap()
        XCTAssertTrue(app.buttons["Close Mushroom"].waitForExistence(timeout: 5))
        keep(app, "list-to-map")
        app.buttons["Close Mushroom"].tap()
        let upstairs = app.buttons["Upstairs"]
        XCTAssertTrue(upstairs.waitForExistence(timeout: 5))
        upstairs.tap()
        XCTAssertTrue(upstairs.isSelected)
        keep(app, "upstairs")
    }

    func testTheInfoPageLightAndDark() {
        let app = launch()
        app.turnGym(to: "Info")
        XCTAssertTrue(app.links["Show the way"].exists || app.buttons["Show the way"].exists)
        keep(app, "info")
        XCUIDevice.shared.appearance = .dark
        keep(app, "info-dark")
        app.turnGym(to: "Sections")
        keep(app, "list-dark")
    }

    func testTheTeamFindsWhatItNeedsTogether() {
        let app = launch(["-bwSectionRole", "team"])
        app.turnGym(to: "Info")
        XCTAssertTrue(app.staticTexts["Run this gym"].exists)
        keep(app, "info-team")
        app.buttons["gym-sections"].tap()
        XCTAssertTrue(app.staticTexts["Add a section"].waitForExistence(timeout: 5))
        keep(app, "manage-sections")
    }

    func testDark() {
        XCUIDevice.shared.appearance = .dark
        let app = launch()
        keep(app, "dark-first")
        tapMushroom(in: app)
        XCTAssertTrue(app.buttons["Close Mushroom"].waitForExistence(timeout: 5))
        keep(app, "dark-section")
    }

    func testTheLargestText() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        keep(app, "largest-first")
        app.buttons["Filter"].tap()
        XCTAssertTrue(app.buttons["Red"].waitForExistence(timeout: 5))
        keep(app, "largest-filter")
    }

    func testOnItsSide() {
        let app = launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["gym-page-map"].waitForNonExistence(timeout: 5), "the map has a page of its own")
        keep(app, "side-first")
        XCTAssertTrue(map(in: app).exists)
    }

    private func launch(_ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "walls",
            "-bwWallFixtures", "YES", "-bwTabSamples", "gyms,map", "-bwOpenLink", Self.gym,
        ] + more
        app.launch()
        XCTAssertTrue(map(in: app).waitForExistence(timeout: 20), "the map did not come up")
        return app
    }

    private func swipeBack(in app: XCUIApplication) {
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5))
        edge.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
    }

    private func map(in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)["gym-map"]
    }

    /// Its middle while the whole ground floor shows: 24 by 32 units from 1,1, laid out as `GymMapViewport.fit` does.
    private func tapMushroom(in app: XCUIApplication) {
        let map = map(in: app)
        let (width, height) = (map.frame.width - 20, map.frame.height - 96 - 10)
        let scale = min(width / 24, height / 32)
        let x = 10 + (width - 24 * scale) / 2 + 11.9 * scale
        let y = 96 + (height - 32 * scale) / 2 + 15.2 * scale
        map.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)).tap()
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

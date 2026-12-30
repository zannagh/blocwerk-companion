import XCTest

/// Mats, climbing walls and stairs on a gym's map, and a section's piece of it (`-bwTabSamples gyms,map`).
@MainActor
final class GymMapLayersUITests: XCTestCase {
    private static let gym = "https://blocwerk.invalid/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001"
    private static let mushroom = "\(gym)/sections/6b1b0c2e-2222-4a6f-9c11-000000e10002"
    private static let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testTheGymsPage() {
        let app = launch(Self.gym, until: "gym-map")
        keep(app, "layers-gym-light")
        element("gym-map", in: app).pinch(withScale: 2.4, velocity: 2)
        keep(app, "layers-gym-zoomed")
    }

    func testTheGymsPageDark() {
        XCUIDevice.shared.appearance = .dark
        keep(launch(Self.gym, until: "gym-map"), "layers-gym-dark")
    }

    func testTheGymsPageWithTheLargestText() {
        keep(launch(Self.gym, until: "gym-map", Self.largest), "layers-gym-largest")
    }

    func testTheSectionsPage() {
        keep(launch(Self.mushroom, until: "section-map"), "section-map-light")
    }

    /// Wide enough for its neighbour's name to show beside it.
    func testASectionBesideAnother() {
        let link = "\(Self.gym)/sections/6b1b0c2e-2222-4a6f-9c11-000000e10000"
        keep(launch(link, until: "section-map"), "section-map-neighbour")
    }

    func testTheSectionsPageDark() {
        XCUIDevice.shared.appearance = .dark
        keep(launch(Self.mushroom, until: "section-map"), "section-map-dark")
    }

    func testTheSectionsPageWithTheLargestText() {
        let app = launch(Self.mushroom, until: "section-map", Self.largest)
        keep(app, "section-map-largest-top")
        app.swipeUp(velocity: .slow)
        keep(app, "section-map-largest")
    }

    func testADotOpensItsBoulderAndBackLeadsToTheSectionAsLeft() {
        let app = launch(Self.mushroom, until: "section-map")
        app.buttons["Green"].tap()
        XCTAssertTrue(app.buttons["Green"].isSelected)
        let map = element("section-map", in: app)
        let before = map.frame
        keep(app, "section-map-filtered")
        tapFirstDot(on: map)
        XCTAssertTrue(map.waitForNonExistence(timeout: 5), "the boulder did not open")
        keep(app, "section-map-boulder")
        swipeBack(in: app)
        XCTAssertTrue(map.waitForExistence(timeout: 5), "back does not lead to the section")
        XCTAssertTrue(app.buttons["Green"].isSelected)
        XCTAssertEqual(map.frame.minY, before.minY, accuracy: 1)
    }

    func testOneFingerOnTheMapScrollsThePage() {
        let app = launch(Self.mushroom, until: "section-map")
        let map = element("section-map", in: app)
        let before = map.frame.minY
        map.swipeUp(velocity: .slow)
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertLessThan(map.frame.minY, before - 20, "the page did not scroll")
        XCTAssertFalse(app.buttons["Whole section"].exists, "one finger moved the map")
        keep(app, "section-map-scrolled")
    }

    func testAPinchZoomsAndWholeSectionComesBack() {
        let app = launch(Self.mushroom, until: "section-map")
        let map = element("section-map", in: app)
        let before = map.frame.minY
        XCTAssertFalse(app.buttons["Whole section"].exists)
        map.pinch(withScale: 2.5, velocity: 2)
        let whole = app.buttons["Whole section"]
        XCTAssertTrue(whole.waitForExistence(timeout: 5), "the pinch did not zoom")
        XCTAssertEqual(map.frame.minY, before, accuracy: 1, "the page scrolled with two fingers")
        keep(app, "section-map-zoomed")

        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Green, Grade")).firstMatch
        let boulder = row.exists ? row : app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Green")).element(boundBy: 1)
        boulder.tap()
        XCTAssertTrue(map.waitForNonExistence(timeout: 5))
        swipeBack(in: app)
        XCTAssertTrue(whole.waitForExistence(timeout: 5), "the zoom was not kept")
        whole.tap()
        XCTAssertTrue(whole.waitForNonExistence(timeout: 5))
    }

    func testANewBouldersPlaceIsTapped() {
        let app = launch(Self.mushroom, until: "section-map", ["-bwSectionRole", "team"])
        let add = app.buttons["Add boulders"]
        for _ in 0..<8 where !add.isHittable {
            app.swipeUp(velocity: .slow)
        }
        add.tap()
        let map = element("boulder-spot", in: app)
        XCTAssertTrue(map.waitForExistence(timeout: 10), "the form has no map")
        for _ in 0..<8 where !map.isHittable {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertFalse(app.buttons["Take it off the map"].exists)
        tapFirstDot(on: map)
        XCTAssertTrue(app.buttons["Take it off the map"].waitForExistence(timeout: 5), "the tap set no place")
        keep(app, "boulder-spot")
    }

    private func launch(_ link: String, until map: String, _ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "walls",
            "-bwWallFixtures", "YES", "-bwTabSamples", "gyms,map", "-bwOpenLink", link,
        ] + more
        app.launch()
        XCTAssertTrue(element(map, in: app).waitForExistence(timeout: 20), "the map did not come up")
        return app
    }

    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    /// The Mushroom's first boulder, at 10.95, 13.27 of the floor, laid out as `SectionMapModel` fits its box: 11 by 12
    /// units from 7.4, 10.2.
    private func tapFirstDot(on map: XCUIElement) {
        let (width, height) = (map.frame.width - 16, map.frame.height - 16)
        let scale = min(width / 11, height / 12, 40)
        let x = 8 + (width - 11 * scale) / 2 + 3.55 * scale
        let y = 8 + (height - 12 * scale) / 2 + 3.07 * scale
        map.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)).tap()
    }

    private func swipeBack(in app: XCUIApplication) {
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5))
        edge.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

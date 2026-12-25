import XCTest

/// A missing hold on the photo over the fixtures: a hold tapped, the bare wall tapped, Skip, from the deck, and for a
/// moderator.
@MainActor
final class LookOverPhotoUITests: XCTestCase {
    private static let wall = "https://blocwerk.invalid/walls/5c97d764-de30-4729-876a-057113711c6a"
    private let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
    /// The fixtures' photo, and where its holds are, in shares of it.
    private let photo = CGSize(width: 900, height: 1200)
    private let purple = CGPoint(x: 0.5, y: 0.5)
    private let beside = CGPoint(x: 0.42, y: 0.42)
    private let orange = CGPoint(x: 0.3, y: 0.7)
    private let bare = CGPoint(x: 0.37, y: 0.64)

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.appearance = .light
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testAHoldThenTheBareWallAreAnswered() {
        let app = launch()
        open(app)
        XCTAssertTrue(app.staticTexts["1 of 2"].exists)
        keep(app, "photo")
        tap(app, beside, from: purple)
        XCTAssertTrue(app.buttons["It is this hold"].waitForExistence(timeout: 10), "no question")
        keep(app, "photo-hold")
        app.buttons["It is this hold"].tap()
        XCTAssertTrue(app.staticTexts["The orange hold"].waitForExistence(timeout: 10), "the next one did not come")
        XCTAssertTrue(app.staticTexts["2 of 2"].exists)
        tap(app, bare, from: orange)
        XCTAssertTrue(app.buttons["It is here"].waitForExistence(timeout: 10), "no question")
        keep(app, "photo-spot")
        app.buttons["It is here"].tap()
        let moved = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Moved to where it is"))
        XCTAssertTrue(moved.firstMatch.waitForExistence(timeout: 10), "the page did not close on the last one")
    }

    func testSkipGoesRoundAndListCloses() {
        let app = launch()
        open(app)
        app.buttons["Skip"].tap()
        XCTAssertTrue(app.staticTexts["The orange hold"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["2 of 2"].exists)
        app.buttons["Skip"].tap()
        XCTAssertTrue(app.staticTexts["The purple hold"].waitForExistence(timeout: 10))
        app.buttons["photo-close"].tap()
        XCTAssertTrue(app.buttons["Show it on the photo"].waitForExistence(timeout: 10))
    }

    func testFromTheDeckAllOfThemInTheDark() {
        XCUIDevice.shared.appearance = .dark
        let app = launch()
        app.segmentedControls.buttons["One by one"].tap()
        let show = app.buttons["Show it on the photo"]
        reach(app, show)
        show.tap()
        XCTAssertTrue(app.otherElements["lookover-stage"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["1 of 4"].exists)
        keep(app, "photo-dark")
        app.buttons["photo-Settle"].tap()
        XCTAssertTrue(app.staticTexts["2 of 4"].waitForExistence(timeout: 10))
        app.buttons["photo-RemoveHold"].tap()
        let question = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Remove this hold from the wall?"))
        XCTAssertTrue(question.firstMatch.waitForExistence(timeout: 10), "not asked")
        keep(app, "photo-remove")
    }

    func testAtTheLargestTextTheButtonsStayInReach() {
        let app = launch(largest)
        open(app)
        keep(app, "photo-largest")
        tap(app, beside, from: purple)
        let confirm = app.buttons["It is this hold"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 10), "no question")
        XCTAssertTrue(confirm.isHittable && app.buttons["Cancel"].isHittable)
        keep(app, "photo-largest-hold")
        app.buttons["Cancel"].tap()
        XCTAssertFalse(confirm.exists)
    }

    func testAModeratorPicksNoHold() {
        let app = launch(["-bwModerator", "YES"])
        open(app)
        keep(app, "photo-moderator")
        tap(app, beside, from: purple)
        XCTAssertFalse(app.buttons["It is this hold"].waitForExistence(timeout: 3))
        let hint = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Only a wall admin"))
        XCTAssertTrue(hint.firstMatch.exists, "the hint did not come back")
    }

    private func launch(_ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwOpenLink", "\(Self.wall)", "-bwLookOverSample", "YES", "-bwLookOverList", "YES",
        ] + more
        app.launch()
        let chip = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "All findings")).firstMatch
        XCTAssertTrue(chip.waitForExistence(timeout: 30), "the list did not open")
        return app
    }

    /// From the purple hold's line of the list to its photo.
    private func open(_ app: XCUIApplication) {
        let line = app.buttons.matching(identifier: "lookover-line")
            .matching(NSPredicate(format: "label CONTAINS %@", "The purple hold")).firstMatch
        reach(app, line)
        line.tap()
        let show = app.buttons["Show it on the photo"]
        reach(app, show)
        show.tap()
        XCTAssertTrue(app.otherElements["lookover-stage"].waitForExistence(timeout: 10), "no photo")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
    }

    /// Taps a spot of the photo, which opens three times as close as the whole of it, on the asked hold's place.
    private func tap(_ app: XCUIApplication, _ spot: CGPoint, from old: CGPoint) {
        let stage = app.otherElements["lookover-stage"]
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        let scale = 3 * min(stage.frame.width / photo.width, stage.frame.height / photo.height)
        let offset = CGVector(
            dx: (spot.x - old.x) * photo.width * scale, dy: (spot.y - old.y) * photo.height * scale)
        stage.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).withOffset(offset).tap()
    }

    /// Scrolls until the element is clear of the screen's foot.
    private func reach(_ app: XCUIApplication, _ element: XCUIElement) {
        for _ in 0..<12 where !element.exists || !element.isHittable || element.frame.maxY > app.frame.maxY - 40 {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(element.isHittable, "\(element) is not in reach")
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

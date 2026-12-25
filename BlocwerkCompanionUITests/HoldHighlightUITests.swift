import XCTest

/// The hold editor after a wall update (`-bwHoldChanges`): the highlights of what changed, of usage and of missing details,
/// one kind alone, and the walk.
/// Keeps a picture of each step.
@MainActor
final class HoldHighlightUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testTheHighlightTheWalkAndOneKindAlone() {
        XCUIDevice.shared.appearance = .light
        let app = launch()
        keep("changes-off", of: app)
        showChanges(in: app)
        XCTAssertTrue(app.staticTexts["Go through them one by one"].waitForExistence(timeout: 5))
        keep("changes-on", of: app)

        app.buttons["Next hold"].tap()
        XCTAssertTrue(app.buttons["Let go of this hold"].waitForExistence(timeout: 5), "the walk picked no hold")
        keep("changes-walk", of: app)
        for _ in 0..<6 {
            app.buttons["Next hold"].tap()
        }
        let place = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "7 of 35")).firstMatch
        XCTAssertTrue(place.waitForExistence(timeout: 5), "the walk lost its place")
        keep("changes-walk-on", of: app)
        app.buttons["Let go of this hold"].tap()

        let new = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "New, ")).firstMatch
        new.tap()
        XCTAssertTrue(new.isSelected)
        // The chip's own fading is over once the photo shows whole.
        app.buttons["Whole photo"].tap()
        _ = app.staticTexts["never there"].waitForExistence(timeout: 1)
        keep("changes-only-new", of: app)
        app.buttons["Stop highlighting"].tap()
        XCTAssertTrue(app.buttons["Next hold"].waitForNonExistence(timeout: 5))
    }

    /// The dark is drawn with the holds; while the photo moves it has to go along.
    func testTheDarkStaysWhileThePhotoIsZoomedOut() {
        XCUIDevice.shared.appearance = .dark
        let app = launch()
        showChanges(in: app)
        app.buttons["Next hold"].tap()
        keep("changes-dark-walk", of: app)
        app.buttons["Let go of this hold"].tap()
        let photo = app.otherElements.matching(NSPredicate(format: "label BEGINSWITH %@", "Panel photo with")).firstMatch
        app.buttons["Whole photo"].tap()
        _ = app.staticTexts["never there"].waitForExistence(timeout: 1)
        keep("changes-dark-all", of: app)
        photo.pinch(withScale: 2.5, velocity: 2)
        keep("changes-dark-zoomed", of: app)
        photo.pinch(withScale: 0.3, velocity: -2)
        keep("changes-dark-whole", of: app)
    }

    func testTheLargestText() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        showChanges(in: app)
        app.buttons["Next hold"].tap()
        XCTAssertTrue(app.buttons["Next hold"].isHittable)
        keep("changes-largest", of: app)
    }

    func testTheLayersSheetAndTheHoldNames() {
        lookAtTheSheet(launch(), "layers")
    }

    func testTheLayersSheetInTheDark() {
        XCUIDevice.shared.appearance = .dark
        lookAtTheSheet(launch(), "layers-dark")
    }

    func testTheLayersSheetInTheLargestText() {
        lookAtTheSheet(launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]), "layers-largest")
    }

    func testUsageNeverAloneAndAStepOfItsWalk() {
        XCUIDevice.shared.appearance = .light
        let app = launch()
        button(in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Usage,")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the sheet did not show")
        keep("usage-sheet", of: app)
        row.tap()
        lookAtUsage(app, "usage")
        let never = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Never used, ")).firstMatch
        never.tap()
        XCTAssertTrue(never.isSelected)
        app.buttons["Whole photo"].tap()
        _ = app.staticTexts["never there"].waitForExistence(timeout: 1)
        keep("usage-never", of: app)
        app.buttons["Next hold"].tap()
        XCTAssertTrue(walkLine("No boulder uses it", in: app).waitForExistence(timeout: 5), "the walk does not say it")
        XCTAssertTrue(cardLine("No boulder uses it", in: app).exists, "the card does not say what the walk says")
        keep("usage-never-walk", of: app)
    }

    func testUsageInTheDark() {
        XCUIDevice.shared.appearance = .dark
        let app = launch()
        show("Usage", in: app)
        lookAtUsage(app, "usage-dark")
    }

    func testUsageInTheLargestText() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        show("Usage", in: app)
        lookAtUsage(app, "usage-largest")
    }

    func testMissingDetailsAndNoGripTypeAlone() {
        XCUIDevice.shared.appearance = .light
        let app = launch()
        show("Missing details", in: app)
        lookAtMissing(app, "missing")
        let grip = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Without a grip type, ")).firstMatch
        for _ in 0..<3 where !grip.isHittable {
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Without a colour, ")).firstMatch.swipeLeft()
        }
        grip.tap()
        XCTAssertTrue(grip.isSelected)
        app.buttons["Whole photo"].tap()
        _ = app.staticTexts["never there"].waitForExistence(timeout: 1)
        keep("missing-grip", of: app)
        app.buttons["Next hold"].tap()
        XCTAssertTrue(walkLine("It has no grip type yet", in: app).waitForExistence(timeout: 5), "the walk does not say it")
        keep("missing-grip-walk", of: app)
    }

    func testMissingDetailsInTheDark() {
        XCUIDevice.shared.appearance = .dark
        let app = launch()
        show("Missing details", in: app)
        lookAtMissing(app, "missing-dark")
    }

    func testMissingDetailsInTheLargestText() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        button(in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Missing details,")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the sheet did not show")
        keep("missing-largest-sheet", of: app)
        app.swipeUp()
        for _ in 0..<5 where !row.isHittable {
            app.swipeUp()
        }
        keep("missing-largest-sheet-lower", of: app)
        row.tap()
        XCTAssertTrue(app.buttons["Next hold"].waitForExistence(timeout: 5), "the highlight did not show")
        lookAtMissing(app, "missing-largest")
        XCTAssertTrue(app.buttons["Next hold"].isHittable)
    }

    /// The highlight as it opens, and a step of its walk with the card.
    private func lookAtMissing(_ app: XCUIApplication, _ name: String) {
        XCTAssertTrue(app.staticTexts["Go through them one by one"].waitForExistence(timeout: 5))
        keep("\(name)-on", of: app)
        app.buttons["Next hold"].tap()
        XCTAssertTrue(app.buttons["Let go of this hold"].waitForExistence(timeout: 5), "the walk picked no hold")
        XCTAssertTrue(walkLine("It has no colour yet", in: app).waitForExistence(timeout: 5), "the walk does not say it")
        // The photo flies to the hold.
        _ = app.staticTexts["never there"].waitForExistence(timeout: 1)
        keep("\(name)-walk", of: app)
        app.buttons["Let go of this hold"].tap()
    }

    /// The highlight as it opens, and a step of its walk: the card's line says what the walk's says.
    private func lookAtUsage(_ app: XCUIApplication, _ name: String) {
        XCTAssertTrue(app.staticTexts["Boulders per hold, and the number of holds"].waitForExistence(timeout: 5))
        keep("\(name)-on", of: app)
        app.buttons["Next hold"].tap()
        XCTAssertTrue(app.buttons["Let go of this hold"].waitForExistence(timeout: 5), "the walk picked no hold")
        // The photo flies to the hold.
        _ = app.staticTexts["never there"].waitForExistence(timeout: 1)
        keep("\(name)-walk", of: app)
        let walk = walkLine("Used by ", in: app)
        XCTAssertTrue(walk.waitForExistence(timeout: 5), "the walk says no number")
        let used = walk.label.range(of: #"Used by \d+ boulders?"#, options: .regularExpression).map { String(walk.label[$0]) }
        XCTAssertTrue(cardLine(used ?? "no number", in: app).exists, "the card does not say what the walk says")
        app.buttons["Let go of this hold"].tap()
    }

    /// The two lines between the arrows, read as one.
    private func walkLine(_ words: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS ' of ' AND label CONTAINS %@", words)).firstMatch
    }

    /// The card reads its name and its line as one.
    private func cardLine(_ words: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'hand hold' AND label CONTAINS %@", words)).firstMatch
    }

    /// Opens the sheet, switches the names on by a tap on the word, and looks at the photo with and without the highlight.
    private func lookAtTheSheet(_ app: XCUIApplication, _ name: String) {
        button(in: app).tap()
        let names = app.switches.matching(NSPredicate(format: "label BEGINSWITH %@", "Hold names")).firstMatch
        XCTAssertTrue(names.waitForExistence(timeout: 5), "the sheet did not show")
        keep("\(name)-sheet", of: app)
        // Below the highlights the switches may be cut off, in the largest text far below.
        let isInSight = { names.exists && names.isHittable && names.frame.maxY < app.frame.maxY - 40 }
        if !isInSight() {
            for _ in 0..<5 where !isInSight() {
                app.swipeUp()
            }
            keep("\(name)-sheet-lower", of: app)
        }
        XCTAssertEqual(names.value as? String, "0")
        names.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).tap()
        XCTAssertEqual(names.value as? String, "1", "a tap on the row did not turn the switch")
        names.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        XCTAssertEqual(names.value as? String, "0", "the switch itself did not turn")
        names.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(names.waitForNonExistence(timeout: 5))
        keep("\(name)-names", of: app)
        showChanges(in: app)
        keep("\(name)-names-highlight", of: app)
        app.buttons["Next hold"].tap()
        // The photo flies to the hold.
        _ = app.staticTexts["never there"].waitForExistence(timeout: 1)
        keep("\(name)-names-picked", of: app)
    }

    private func showChanges(in app: XCUIApplication) {
        show("Changes", in: app)
    }

    private func show(_ highlight: String, in app: XCUIApplication) {
        button(in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(highlight),")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the sheet did not show")
        row.tap()
        XCTAssertTrue(app.buttons["Next hold"].waitForExistence(timeout: 5), "the highlight did not show")
    }

    private func button(in app: XCUIApplication) -> XCUIElement {
        app.buttons["Layers and highlights"].firstMatch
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
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES", "-bwHoldChanges", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "holds",
        ] + more
        app.launch()
        XCTAssertTrue(button(in: app).waitForExistence(timeout: 60), "the button did not show")
        return app
    }
}

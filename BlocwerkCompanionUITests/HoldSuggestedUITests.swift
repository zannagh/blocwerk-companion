import XCTest

/// "Suggested colours": the walk goes on by itself, and "Keep" stays where it is. Keeps a picture of each step.
@MainActor
final class HoldSuggestedUITests: XCTestCase {
    private static let largestText = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testKeepStaysWhereItIs() {
        XCUIDevice.shared.appearance = .light
        keepSixTimes(launch(), "suggested")
    }

    func testKeepStaysWhereItIsInTheLargestText() {
        keepSixTimes(launch(Self.largestText), "suggested-largest")
    }

    /// What a double tap does on the screen; the time after a step is held in the unit tests, as the second tap here does
    /// not reach the next hold even without it.
    func testAFastDoubleTapKeepsOneHoldAndTheWayBackShowsIt() {
        let app = launch()
        show(in: app)
        let waiting = count(app)
        app.buttons["Next hold"].tap()
        let button = keepButton(app)
        XCTAssertTrue(button.waitForExistence(timeout: 5), "the card has no Keep")
        pause(app)
        button.doubleTap()
        XCTAssertTrue(line("1 of \(waiting - 1),", in: app).waitForExistence(timeout: 5), "not exactly one hold was kept")
        // Once it has been seen, a tap keeps the next one.
        pause(app)
        button.tap()
        XCTAssertTrue(line("1 of \(waiting - 2),", in: app).waitForExistence(timeout: 5), "Keep did not count")
        app.buttons["Previous hold"].tap()
        XCTAssertTrue(line("Answered", in: app).waitForExistence(timeout: 5), "the way back did not lead to it")
        XCTAssertTrue(line("You can still change its colour", in: app).exists)
        XCTAssertFalse(button.exists)
        XCTAssertTrue(app.buttons["Colour of this hold"].exists)
        pause(app)
        keep("suggested-answered", of: app)
        app.buttons["Colour of this hold"].tap()
        pause(app)
        keep("suggested-menu", of: app)
    }

    func testAnotherColourFromTheMenuGoesOnInTheDark() {
        XCUIDevice.shared.appearance = .dark
        let app = launch()
        show(in: app)
        keep("suggested-dark-on", of: app)
        let waiting = count(app)
        app.buttons["Next hold"].tap()
        XCTAssertTrue(keepButton(app).waitForExistence(timeout: 5), "the card has no Keep")
        pause(app)
        keep("suggested-dark-step", of: app)
        app.buttons["Colour of this hold"].tap()
        app.buttons["Purple"].firstMatch.tap()
        XCTAssertTrue(line("1 of \(waiting - 1),", in: app).waitForExistence(timeout: 5), "the walk did not go on")
    }

    /// The first six hold a new one and named ones, and their cards say different things above the row.
    private func keepSixTimes(_ app: XCUIApplication, _ name: String) {
        show(in: app)
        keep("\(name)-on", of: app)
        app.buttons["Next hold"].tap()
        let button = keepButton(app)
        XCTAssertTrue(button.waitForExistence(timeout: 5), "the card has no Keep")
        pause(app)
        keep("\(name)-step", of: app)
        let frame = button.frame
        var cards: Set<String> = []
        for step in 1...6 {
            XCTAssertTrue(button.isHittable, "Keep is not in sight at step \(step)")
            cards.insert(card(app).label)
            button.tap()
            // The photo flies to the next hold.
            pause(app)
            assertSame(button.frame, frame, "Keep moved after step \(step)")
            if step == 3 {
                keep("\(name)-three-kept", of: app)
            }
        }
        XCTAssertTrue(cards.contains { $0.contains("jug under the left end") }, "no hold with a long name: \(cards)")
        XCTAssertGreaterThan(cards.count, 2, "the cards did not differ")
    }

    /// The same to the point; the screen's thirds come with rounding in the last places.
    private func assertSame(_ a: CGRect, _ b: CGRect, _ message: String) {
        for (x, y) in [(a.minX, b.minX), (a.minY, b.minY), (a.width, b.width), (a.height, b.height)] {
            XCTAssertEqual(x, y, accuracy: 0.01, message)
        }
    }

    private func keepButton(_ app: XCUIApplication) -> XCUIElement {
        app.buttons["Keep proposed colour"]
    }

    /// The card reads its name and its line as one.
    private func card(_ app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'hold' AND label CONTAINS 'boulder'")).firstMatch
    }

    private func line(_ words: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
    }

    /// How many the walk says are waiting, before its first step.
    private func count(_ app: XCUIApplication) -> Int {
        let line = line("with a suggested colour", in: app)
        XCTAssertTrue(line.waitForExistence(timeout: 5), "the walk says no number")
        return Int(line.label.prefix { $0.isNumber }) ?? 0
    }

    private func pause(_ app: XCUIApplication) {
        _ = app.staticTexts["never there"].waitForExistence(timeout: 1)
    }

    private func show(in app: XCUIApplication) {
        app.buttons["Layers and highlights"].firstMatch.tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Suggested colours,")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the sheet did not show")
        for _ in 0..<6 where !row.isHittable {
            app.swipeUp()
        }
        row.tap()
        XCTAssertTrue(app.buttons["Next hold"].waitForExistence(timeout: 5), "the highlight did not show")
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
        XCTAssertTrue(app.buttons["Layers and highlights"].firstMatch.waitForExistence(timeout: 60), "the editor did not show")
        return app
    }
}

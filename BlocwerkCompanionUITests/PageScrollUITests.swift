import XCTest

/// A finger that starts on something it could also press or drag still scrolls the page: the progression charts, the
/// revise's "Hold to see original", a training photo. Sample data, no server.
@MainActor
final class PageScrollUITests: XCTestCase {
    private let wall = "5c97d764-de30-4729-876a-057113711c6a"
    /// It has holds, so its revise has an original to show.
    private let boulder = "745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    // MARK: Charts

    func testADragOnAChartScrolls() { assertScrolls(openChart(), at: 0.5, velocity: .default) }
    func testASlowDragOnAChartScrolls() { assertScrolls(openChart(), at: 0.5, velocity: .slow) }
    func testAFlickOnAChartScrolls() { assertScrolls(openChart(), at: 0.5, velocity: XCUIGestureVelocity(5000)) }

    func testAHeldFingerReadsTheChartAndThePageHoldsStill() {
        let title = openChart()
        let before = title.frame.minY
        let from = chartPoint(title, 0.5)
        from.press(forDuration: 0.9, thenDragTo: from.withOffset(CGVector(dx: 60, dy: -90)), withVelocity: .slow, thenHoldForDuration: 0.4)
        settle()
        XCTAssertEqual(title.frame.minY, before, accuracy: 2, "the page moved under a finger that reads the chart")
        assertScrolls(title, at: 0.5, velocity: .default)
    }

    func testASidewaysDragOnAChartTurnsThePage() {
        let from = chartPoint(openChart(), 0.8)
        from.press(forDuration: 0.02, thenDragTo: from.withOffset(CGVector(dx: -250, dy: 0)), withVelocity: .default, thenHoldForDuration: 0.05)
        XCTAssertTrue(XCUIApplication().staticTexts["All activities"].waitForExistence(timeout: 5), "the page did not turn")
    }

    // MARK: Hold to see original

    func testADragOnHoldToSeeOriginalScrolls() {
        let button = openRevise()
        let before = button.frame.minY
        up(button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)), velocity: .default)
        XCTAssertLessThan(button.frame.minY, before - 60, "a drag on the button does not scroll the page")
    }

    func testHoldingItKeepsThePageStill() {
        let button = openRevise()
        let before = button.frame.minY
        let from = button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.6, thenDragTo: from.withOffset(CGVector(dx: 0, dy: -90)), withVelocity: .slow, thenHoldForDuration: 0.4)
        settle()
        XCTAssertEqual(button.frame.minY, before, accuracy: 2, "the page moved while the original was shown")
        XCTAssertEqual(button.value as? String, "Hidden", "the original stayed up")
    }

    // MARK: Training photo

    func testADragOnATrainingPhotoScrolls() {
        let photo = openTraining()
        let before = photo.frame.minY
        up(photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)), velocity: .default)
        XCTAssertLessThan(photo.frame.minY, before - 60, "a drag on the training photo does not scroll the page")
    }

    func testAPickedHoldMovesAndThePageHoldsStill() {
        let photo = openTraining()
        let hold = photo.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.3))
        hold.tap()
        settle()
        let before = photo.frame.minY
        up(hold, velocity: .slow)
        XCTAssertEqual(photo.frame.minY, before, accuracy: 2, "the page moved with the hold")
        XCTAssertTrue(XCUIApplication().buttons["Discard"].exists, "the hold did not move")
        // Beside the picked hold the page scrolls.
        up(photo.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.3)), velocity: .default)
        XCTAssertLessThan(photo.frame.minY, before - 60, "a drag beside the picked hold does not scroll the page")
    }

    func testADragOnTheAreasTabDrawsAndThePageHoldsStill() {
        let photo = openTraining()
        XCUIApplication().buttons["Areas"].tap()
        settle()
        let before = photo.frame.minY
        let from = photo.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5))
        from.press(forDuration: 0.02, thenDragTo: from.withOffset(CGVector(dx: 120, dy: -120)), withVelocity: .slow, thenHoldForDuration: 0.1)
        settle()
        XCTAssertEqual(photo.frame.minY, before, accuracy: 2, "the page moved while a box was drawn")
    }

    // MARK: Pages

    private func openChart() -> XCUIElement {
        launch(["-bwInitialTab", "activity", "-bwActivityFixtures", "YES", "-bwActivityPage", "overview", "-bwActivityAnchor", "progression"])
        let title = XCUIApplication().staticTexts["Training progression"]
        XCTAssertTrue(title.waitForExistence(timeout: 20))
        settle()
        return title
    }

    private func openRevise() -> XCUIElement {
        launch([
            "-bwInitialTab", "walls", "-bwWallFixtures", "YES", "-bwOpenWall", wall, "-bwOpenBoulder", boulder, "-bwOpenSetter", "revise",
            "-bwThenSample", "YES",
        ])
        let app = XCUIApplication()
        let button = app.buttons["Hold to see original"]
        XCTAssertTrue(button.waitForExistence(timeout: 20))
        for _ in 0..<6 where button.frame.midY > app.frame.height * 0.7 {
            let side = app.coordinate(withNormalizedOffset: CGVector(dx: 0.985, dy: 0.7))
            side.press(forDuration: 0.02, thenDragTo: side.withOffset(CGVector(dx: 0, dy: -200)), withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        settle()
        return button
    }

    private func openTraining() -> XCUIElement {
        launch(["-bwInitialTab", "tools", "-bwOpenTool", "wall-training", "-bwTrainingSample", "YES"])
        let app = XCUIApplication()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Sample wall'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 20))
        row.tap()
        let photo = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Training photo'")).firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 20))
        settle()
        return photo
    }

    private func launch(_ arguments: [String]) {
        let app = XCUIApplication()
        app.launchArguments = ["-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn"] + arguments
        app.launch()
    }

    // MARK: Fingers

    /// On the chart under its title, right of the axis' own strip.
    private func chartPoint(_ title: XCUIElement, _ x: CGFloat) -> XCUICoordinate {
        let app = XCUIApplication()
        return app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: app.frame.width * x, dy: title.frame.maxY + 70))
    }

    private func assertScrolls(_ title: XCUIElement, at x: CGFloat, velocity: XCUIGestureVelocity) {
        let before = title.frame.minY
        up(chartPoint(title, x), velocity: velocity)
        XCTAssertLessThan(title.frame.minY, before - 60, "a drag on the chart does not scroll the page")
    }

    private func up(_ from: XCUICoordinate, velocity: XCUIGestureVelocity) {
        from.press(forDuration: 0.02, thenDragTo: from.withOffset(CGVector(dx: 0, dy: -120)), withVelocity: velocity, thenHoldForDuration: 0.2)
        settle()
    }

    private func settle() {
        RunLoop.current.run(until: Date().addingTimeInterval(1.2))
    }
}

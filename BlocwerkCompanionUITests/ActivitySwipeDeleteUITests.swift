import XCTest

/// Swipe to delete on the activity list (the captured fixtures): a row opens to its bin, a scroll closes it, the bin
/// asks before deleting a whole activity, and on the overview a sideways drag still turns the page.
@MainActor
final class ActivitySwipeDeleteUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testARowOpensAScrollClosesItAndTheBinAsksFirst() {
        let app = launch(page: "list")
        let row = firstActivityRow(in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 20))
        let closed = row.frame
        // One accessibility element per row (VoiceOver reaches its Delete action there): what was in it and how
        // long it took are on the same element.
        XCTAssertNotNil(row.label.range(of: #"\d+m$"#, options: .regularExpression), "the row is not one element: \(row.label)")

        UITestSwipes.sideways(from: row, by: -160)
        XCTAssertTrue(wait { row.frame.minX < closed.minX - 40 }, "the row did not open: \(row.frame) from \(closed)")

        app.swipeUp(velocity: .slow)
        app.swipeDown(velocity: .slow)
        XCTAssertTrue(wait { abs(row.frame.minX - closed.minX) < 2 }, "a scroll did not close the row: \(row.frame)")

        UITestSwipes.sideways(from: row, by: -160)
        XCTAssertTrue(wait { row.frame.minX < closed.minX - 40 })
        // The bin sits where the row's right end was.
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: closed.maxX - 30, dy: closed.midY))
            .tap()
        XCTAssertTrue(app.staticTexts["Delete this activity and everything logged in it?"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Delete activity"].exists)
    }

    func testOnTheOverviewASidewaysDragTurnsThePage() {
        let app = launch(page: "overview")
        let row = firstActivityRow(in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 20))

        UITestSwipes.sideways(from: row, by: -250)

        XCTAssertTrue(app.staticTexts["All activities"].waitForExistence(timeout: 5), "the page did not turn")
    }

    private func launch(page: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn",
            "-bwInitialTab", "activity", "-bwActivityFixtures", "YES", "-bwActivityPage", page,
        ] + (page == "overview" ? ["-bwActivityAnchor", "recent"] : [])
        app.launch()
        return app
    }

    /// An activity row: a link whose one label carries what was in it.
    private func firstActivityRow(in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'boulder' OR label CONTAINS 'hangboard'")).firstMatch
    }

    private func wait(_ condition: @escaping () -> Bool, timeout: TimeInterval = 3) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if condition() {
                return true
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        return condition()
    }
}

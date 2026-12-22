import XCTest

/// The × on the reader's own logs under a boulder's Activity (the captured fixtures) is 44 by 44 points and deletes its
/// own log. A tap beside the middle would not show the size: iOS also takes one a little outside a smaller button.
/// The pause after a delete is held by `BoulderActivityTests`: a double tap in the simulator deletes one log without it too.
@MainActor
final class BoulderActivityDeleteUITests: XCTestCase {
    private let wall = "5c97d764-de30-4729-876a-057113711c6a"
    private let boulder = "745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testTheCrossIsLargeEnoughForAFingerAndDeletesItsLog() {
        let app = launch()
        let crosses = app.buttons.matching(identifier: "Delete this log")
        XCTAssertTrue(crosses.firstMatch.waitForExistence(timeout: 60))
        XCTAssertEqual(crosses.count, 2)
        for cross in crosses.allElementsBoundByIndex {
            XCTAssertGreaterThanOrEqual(cross.frame.width.rounded(), 44)
            XCTAssertGreaterThanOrEqual(cross.frame.height.rounded(), 44)
        }

        crosses.element(boundBy: 1).tap()
        XCTAssertTrue(crosses.element(boundBy: 1).waitForNonExistence(timeout: 5), "the log did not go")
        XCTAssertEqual(crosses.count, 1)
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwOpenWall", wall, "-bwOpenBoulder", boulder, "-bwQueueSample", "YES", "-bwScrollToBottom", "YES",
        ]
        app.launch()
        return app
    }
}

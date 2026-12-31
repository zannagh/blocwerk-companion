import XCTest

/// Profile and Tools are beyond the system tab view's five places, which gave them a way "back" that leads nowhere.
final class TabBackButtonUITests: XCTestCase {
    func testTheFirstPageOfProfileAndToolsHasNoBackButton() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwProfileFixtures", "YES", "-bwInitialTab", "profile", "-tabBarCollapsed", "NO",
        ]
        app.launch()
        for tab in ["Profile", "Tools", "Profile"] {
            app.buttons[tab].firstMatch.tap()
            XCTAssertTrue(app.staticTexts[tab].firstMatch.waitForExistence(timeout: 20))
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            let picture = XCTAttachment(screenshot: app.screenshot())
            picture.name = "tab-root-\(tab)"
            picture.lifetime = .keepAlways
            add(picture)
            XCTAssertEqual(app.navigationBars.buttons.count, 0, "a back button on \(tab)")
            // Nor does a swipe from the edge lead to the system's list.
            let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.0, dy: 0.5))
            edge.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
            XCTAssertTrue(app.staticTexts[tab].firstMatch.waitForExistence(timeout: 5), "swiped away from \(tab)")
            XCTAssertFalse(app.staticTexts["More"].exists)
        }
    }
}

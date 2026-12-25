import XCTest

/// What a visitor of a public wall sees of its people: the wall's Activity and Members pages and a boulder's comments.
@MainActor
final class VisitorPeopleUITests: XCTestCase {
    private static let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
    private static let boulder = [
        "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenBoulder", "7ec12dff-470d-4173-a9fd-e5addb1db58c",
    ]

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.appearance = .light
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testTheWallsActivityAndMembers() {
        for (dark, more, name) in [(false, [], "light"), (true, [], "dark"), (false, Self.largest, "largest")] {
            XCUIDevice.shared.appearance = dark ? .dark : .light
            let activity = openHome("home,public", page: "activity", more)
            XCTAssertTrue(text("Brisk Heron sent Corner Problem (6B)", in: activity).waitForExistence(timeout: 10))
            XCTAssertTrue(text("3 Dec 2026", in: activity).exists)
            let request = activity.buttons["Request access"].firstMatch
            XCTAssertTrue(request.waitForExistence(timeout: 10))
            XCTAssertGreaterThan(request.frame.minY, activity.frame.height * 0.55, "the footer leaves the page no room")
            keep(activity, "visitor-activity-\(name)")
            activity.terminate()

            let members = openHome("home,public", page: "members", more)
            XCTAssertTrue(text("Jo Berger", in: members).waitForExistence(timeout: 10))
            XCTAssertTrue(text("Members who don't share their info aren't listed.", in: members).exists)
            XCTAssertTrue(text("Jo Berger, hardest send 7A, score 1240", in: members).exists)
            keep(members, "visitor-members-\(name)")
            members.terminate()
        }
    }

    func testAnOlderInstancePointsToTheMembers() {
        let app = openHome("home,public,older", page: "members", [])
        XCTAssertTrue(text("The wall's climbers are listed here for its members.", in: app).waitForExistence(timeout: 10))
        XCTAssertFalse(text("Jo Berger", in: app).exists)
    }

    func testABouldersCommentsHaveTheirText() {
        for (dark, more, name) in [(false, [], "light"), (true, [], "dark"), (false, Self.largest, "largest")] {
            XCUIDevice.shared.appearance = dark ? .dark : .light
            let app = launch("home,public", ["-bwInitialTab", "walls"] + Self.boulder + more)
            let comment = text("The left foot is the key", in: app)
            XCTAssertTrue(comment.waitForExistence(timeout: 20), "no comment with its text")
            XCTAssertTrue(app.buttons["View in 3D"].firstMatch.exists)
            XCTAssertTrue(text("by a setter", in: app).exists, "the byline is not the visitor's")
            for _ in 0..<14 where !comment.isHittable {
                app.swipeUp(velocity: .slow)
            }
            XCTAssertTrue(comment.isHittable)
            keep(app, "visitor-boulder-\(name)")
            XCTAssertTrue(text("Brisk Heron sent this boulder", in: app).exists)
            app.terminate()
        }
    }

    private func openHome(_ samples: String, page: String, _ more: [String]) -> XCUIApplication {
        let app = launch(samples, ["-bwWallPage", page] + more)
        let home = app.buttons["Home"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 20))
        home.tap()
        return app
    }

    private func text(_ part: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    private func launch(_ samples: String, _ more: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwProfileFixtures", "YES", "-bwTabSamples", samples, "-tabBarCollapsed", "NO",
        ] + more
        app.launch()
        return app
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

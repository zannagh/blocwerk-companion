import XCTest

/// The notice on a boulder marked for review: signing it off when no hold moved, and what stands there when one did.
/// Keeps a picture of each.
@MainActor
final class BoulderReviewUITests: XCTestCase {
    private let wall = "5c97d764-de30-4729-876a-057113711c6a"
    /// The first of the wall's boulders: the sample marks it for review.
    private let marked = "6999b95a-d736-4115-977f-1fbc5e9509cb"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testABoulderWithoutAMovedHoldIsSignedOff() {
        let app = launch(["-bwMovedHolds", "0"])
        let confirm = app.buttons["Confirm, it still works"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 60), "no way to sign it off")
        XCTAssertTrue(app.buttons["Revise Boulder"].exists)
        XCTAssertFalse(app.buttons["Archive"].exists)
        keep("review-marked", of: app)
        confirm.tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 10), "the notice stayed")
        XCTAssertFalse(notice("This boulder is marked for review", in: app).exists)
    }

    func testAMovedHoldIsSaidAndCannotBeSignedOff() {
        XCUIDevice.shared.appearance = .dark
        let app = launch(["-bwMovedHolds", "2"])
        XCTAssertTrue(notice("2 holds of this boulder moved", in: app).waitForExistence(timeout: 60))
        XCTAssertFalse(app.buttons["Confirm, it still works"].exists)
        XCTAssertTrue(app.buttons["Archive"].exists)
        keep("review-moved-dark", of: app)
        app.buttons["Revise Boulder"].tap()
        XCTAssertTrue(app.staticTexts["Revise Boulder"].waitForExistence(timeout: 10))
    }

    func testAnInstanceThatDoesNotSayOffersOnlyRevise() {
        let app = launch()
        XCTAssertTrue(notice("This boulder is marked for review", in: app).waitForExistence(timeout: 60))
        XCTAssertTrue(app.buttons["Revise Boulder"].exists)
        XCTAssertFalse(app.buttons["Confirm, it still works"].exists)
        XCTAssertFalse(app.buttons["Archive"].exists)
    }

    func testTheNoticeFitsTheLargestText() {
        let app = launch(["-bwMovedHolds", "0", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let revise = app.buttons["Revise Boulder"]
        XCTAssertTrue(revise.waitForExistence(timeout: 60))
        for _ in 0..<6 where !revise.isHittable || revise.frame.maxY > app.frame.height * 0.8 {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(revise.isHittable)
        keep("review-marked-largest", of: app)
    }

    func testAGreyPublishSaysWhatIsMissing() {
        let app = launch(["-bwOpenSetter", "new"], opensBoulder: false)
        let missing = app.staticTexts["Choose at least one hold to publish it."]
        for _ in 0..<12 where !missing.waitForExistence(timeout: 1) || !missing.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(missing.isHittable)
        keep("setter-missing", of: app)
    }

    private func notice(_ start: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch
    }

    private func launch(_ more: [String] = [], opensBoulder: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", wall, "-bwMetaSample", "YES",
        ] + (opensBoulder ? ["-bwOpenBoulder", marked] : []) + more
        app.launch()
        return app
    }

    private func keep(_ name: String, of app: XCUIApplication) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

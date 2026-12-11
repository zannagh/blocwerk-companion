import XCTest

/// The Walls tab on a start with the demo wall: signed out (the demo and the sign-in banner), signed in with no wall
/// (the demo below the empty list), signed in with walls (no demo), and the demo unreachable (Retry and Sign in).
/// The demo is answered from the captured fixtures (`-bwDemoStub YES`, the Wide wall), except where it must fail.
@MainActor
final class DemoFirstStartUITests: XCTestCase {
    private static let banner = "Sign in to use Blocwerk with all features"
    private static let offer = "Look around the demo wall"
    private static let failed = "The demo wall could not be loaded"
    private static let invite = "blocwerk-companion://join/abcdefgh12"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testSignedOutOpensOnTheDemoWallWithTheSignInBanner() {
        let app = launch(["-bwAuthStub", "signedOut", "-bwDemoStub", "YES"])
        XCTAssertTrue(app.staticTexts[Self.banner].waitForExistence(timeout: 20), "no sign-in banner over the demo")
        let card = element(in: app, labelled: "Wide")
        XCTAssertTrue(card.waitForExistence(timeout: 10), "no demo card")
        XCTAssertFalse(app.buttons["New Wall"].exists, "a read-only reader was offered New Wall")

        card.tap()
        XCTAssertTrue(app.buttons["Sign in to invite climbers"].waitForExistence(timeout: 10), "the demo wall is not read-only")
    }

    func testSignedInWithNoWallOffersTheDemoBelowTheEmptyList() {
        let app = launch(["-bwAuthStub", "signedIn", "-bwWallFixtures", "YES", "-bwNoWalls", "YES", "-bwDemoStub", "YES"])
        let offer = app.descendants(matching: .any)["demoWallOffer"]
        XCTAssertTrue(offer.waitForExistence(timeout: 20), "no demo below the empty list")
        XCTAssertTrue(element(in: app, labelled: "No walls yet").exists)
        XCTAssertFalse(app.staticTexts[Self.banner].exists, "a signed-in reader got the sign-in banner")

        offer.tap()
        XCTAssertTrue(app.buttons["Sign in to invite climbers"].waitForExistence(timeout: 10), "the offered demo is not read-only")
    }

    func testSignedInWithWallsShowsNoDemo() {
        let app = launch(["-bwAuthStub", "signedIn", "-bwWallFixtures", "YES", "-bwDemoStub", "YES"])
        XCTAssertTrue(element(in: app, labelled: "Wide").waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["New Wall"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["demoWallOffer"].exists, "the demo stayed with walls of one's own")
        XCTAssertFalse(app.staticTexts[Self.banner].exists)
    }

    func testAnUnreachableDemoOffersRetryAndSignIn() {
        let app = launch(["-bwAuthStub", "signedOut"], instance: "https://unreachable.invalid")
        XCTAssertTrue(app.staticTexts[Self.failed].waitForExistence(timeout: 30), "no error state")
        let retry = app.buttons["Retry"]
        XCTAssertTrue(retry.exists)

        retry.tap()
        XCTAssertTrue(app.staticTexts[Self.failed].waitForExistence(timeout: 30), "Retry left the error state empty")
        app.buttons["Sign in"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Sign in to unreachable.invalid"].waitForExistence(timeout: 10), "Sign in did not open")
    }

    func testAnInviteOpenedOnTheDemoWaitsForTheSignIn() {
        let app = launch(["-bwAuthStub", "signedOut", "-bwDemoStub", "YES", "-bwOpenLink", Self.invite])
        XCTAssertTrue(app.staticTexts[Self.banner].waitForExistence(timeout: 20))
        XCTAssertFalse(app.alerts["Join this wall?"].waitForExistence(timeout: 3), "the demo offered to join")
    }

    func testAnInviteIsOfferedOnceSignedIn() {
        let app = launch(["-bwAuthStub", "signedIn", "-bwWallFixtures", "YES", "-bwOpenLink", Self.invite])
        XCTAssertTrue(app.alerts["Join this wall?"].waitForExistence(timeout: 20), "a signed-in reader was not asked to join")
    }

    /// Starts on the default tab, so the test also checks that the app opens on Walls.
    private func launch(_ arguments: [String], instance: String = "https://demo.invalid") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-activeInstance", instance] + arguments
        app.launch()
        return app
    }

    private func element(in app: XCUIApplication, labelled text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
}

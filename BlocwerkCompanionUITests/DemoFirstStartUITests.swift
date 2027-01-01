import XCTest

/// The Walls tab on a start with the demo wall: a fresh install (blocwerk.app, no prompt), signed out (the demo and the
/// sign-in banner), signed in with no wall (the demo below the empty list), signed in with walls (no demo, the saved one
/// forgotten), and the demo unreachable (Retry and Sign in). The demo is answered from the captured fixtures
/// (`-bwDemoStub YES`, the Wide wall) and the account from the auth stub, except where the demo must fail.
@MainActor
final class DemoFirstStartUITests: XCTestCase {
    private static let banner = "Sign in to use Blocwerk with all features"
    private static let offer = "Look around the demo wall"
    private static let failed = "The demo wall could not be loaded"
    private static let invite = "blocwerk-companion://join/abcdefgh12"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// No instance argument: the stored choice is removed (`-bwFreshInstall`), so the app picks blocwerk.app itself.
    func testAFreshInstallOpensOnBlocwerkAppsDemoWithoutAPrompt() {
        let app = XCUIApplication()
        app.launchArguments = ["-bwFreshInstall", "YES", "-bwAuthStub", "signedOut", "-bwDemoStub", "YES"]
        app.launch()
        XCTAssertTrue(app.staticTexts[Self.banner].waitForExistence(timeout: 20), "a fresh install did not open on the demo")
        XCTAssertTrue(element(in: app, labelled: "Wide").waitForExistence(timeout: 10), "no demo card")

        app.buttons["Sign in"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Sign in to blocwerk.app"].waitForExistence(timeout: 10), "blocwerk.app is not the default")

        // The default stays (the next start keeps it) and the settings show the hint for self-hosters.
        app.terminate()
        app.launchArguments = ["-bwAuthStub", "signedOut", "-bwDemoStub", "YES", "-bwInitialTab", "profile", "-bwOpenSettings", "YES"]
        app.launch()
        let hint = element(in: app, labelled: "Running your own Blocwerk?")
        XCTAssertTrue(hint.waitForExistence(timeout: 20), "no self-hoster hint for the default instance")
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
        XCTAssertTrue(app.buttons["Hold inventory"].waitForExistence(timeout: 10), "the offered demo did not open")
        XCTAssertFalse(app.buttons["Invite"].exists, "the offered demo is not read-only")
        XCTAssertFalse(app.buttons["Sign in to invite climbers"].exists, "signing in would not help who is signed in")
    }

    /// Starts from a demo that was read (and saved) signed out; the first wall of one's own forgets it, so the next
    /// signed-out start with the instance unreachable has no saved demo to fall back on.
    func testSignedInWithWallsShowsNoDemo() {
        let instance = "https://forget-demo.invalid"
        let demoRead = launch(["-bwAuthStub", "signedOut", "-bwDemoStub", "YES"], instance: instance)
        XCTAssertTrue(demoRead.staticTexts[Self.banner].waitForExistence(timeout: 20), "the demo was not read first")
        demoRead.terminate()

        let app = launch(["-bwAuthStub", "signedIn", "-bwWallFixtures", "YES", "-bwDemoStub", "YES"], instance: instance)
        XCTAssertTrue(element(in: app, labelled: "Wide").waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["New Wall"].exists)
        // The wait also gives the list time to forget the demo before the app is ended.
        XCTAssertFalse(
            app.descendants(matching: .any)["demoWallOffer"].waitForExistence(timeout: 3), "the demo stayed with walls of one's own")
        XCTAssertFalse(app.staticTexts[Self.banner].exists)
        app.terminate()

        let after = launch(["-bwAuthStub", "signedOut"], instance: instance)
        XCTAssertTrue(after.staticTexts[Self.failed].waitForExistence(timeout: 30), "the saved demo was not forgotten")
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

    /// The invite waits on the demo, then is offered once signed in (the stub's Continue signs in at once).
    func testAnInviteOpenedOnTheDemoWaitsForTheSignIn() {
        let app = launch(["-bwAuthStub", "signedOut", "-bwDemoStub", "YES", "-bwOpenLink", Self.invite])
        XCTAssertTrue(app.staticTexts[Self.banner].waitForExistence(timeout: 20))
        XCTAssertFalse(app.alerts["Join this wall?"].waitForExistence(timeout: 3), "the demo offered to join")

        app.buttons["Sign in"].firstMatch.tap()
        let signIn = app.buttons["Sign in to demo.invalid"]
        XCTAssertTrue(signIn.waitForExistence(timeout: 10), "Sign in did not open")
        signIn.tap()
        let proceed = app.buttons["Continue"]
        XCTAssertTrue(proceed.waitForExistence(timeout: 10))
        proceed.tap()
        let alert = app.alerts["Join this wall?"]
        if !alert.waitForExistence(timeout: 3) {
            app.buttons["Browse"].firstMatch.tap()
        }
        XCTAssertTrue(alert.waitForExistence(timeout: 20), "the invite was not offered after the sign-in")
        XCTAssertTrue(alert.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "before signing in")).firstMatch.exists)
    }

    func testAnInviteIsOfferedOnceSignedIn() {
        let app = launch(["-bwAuthStub", "signedIn", "-bwWallFixtures", "YES", "-bwOpenLink", Self.invite])
        XCTAssertTrue(app.alerts["Join this wall?"].waitForExistence(timeout: 20), "a signed-in reader was not asked to join")
    }

    /// Starts on the default tab, so the test also checks that the app opens on Browse.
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

import XCTest

/// The bottom bar's Home and Session items (`-bwTabSamples`) and "Choose your home".
@MainActor
final class HomeBarUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.appearance = .light
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testAHomeWallIsChosenAndHomeOpensItAgain() {
        let app = launch("none")
        let home = app.buttons["Home"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 20))
        keep(app, "bar-light")
        home.tap()
        let title = app.staticTexts["Choose your home"]
        XCTAssertTrue(title.waitForExistence(timeout: 10), "the chooser is not shown")
        XCTAssertTrue(home.isSelected)
        let wall = app.buttons["Gym Boulder Room"]
        XCTAssertTrue(wall.waitForExistence(timeout: 5))
        keep(app, "choose-light")
        wall.tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 10), "the wall did not open")
        XCTAssertTrue(app.staticTexts["Wide"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertTrue(home.isSelected)
        app.buttons["Browse"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Home walls"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Browse"].firstMatch.isSelected)
        home.tap()
        XCTAssertTrue(app.staticTexts["Home walls"].waitForNonExistence(timeout: 10), "Home did not open the wall again")
        XCTAssertFalse(title.exists, "asked again")
        XCTAssertTrue(home.isSelected)
    }

    func testTheSessionHasHomesPlaceAndLeadsToItsWall() {
        let app = launch("session")
        let session = app.buttons["Session, active"].firstMatch
        XCTAssertTrue(session.waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["Home"].firstMatch.exists)
        XCTAssertEqual(session.frame.midX, app.frame.midX, accuracy: 2, "not in the centre")
        keep(app, "bar-session-light")
        session.tap()
        let go = app.buttons["Go to wall"]
        XCTAssertTrue(go.waitForExistence(timeout: 10))
        XCTAssertTrue(session.isSelected)
        keep(app, "session-page")
        go.tap()
        XCTAssertTrue(go.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Browse"].firstMatch.isSelected, "nothing is highlighted")
    }

    func testTheBarsInTheDark() {
        XCUIDevice.shared.appearance = .dark
        let app = launch("none")
        XCTAssertTrue(app.buttons["Home"].firstMatch.waitForExistence(timeout: 20))
        keep(app, "bar-dark")
        app.buttons["Home"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Gym Boulder Room"].waitForExistence(timeout: 10))
        keep(app, "choose-dark")
        app.terminate()
        let live = launch("session")
        XCTAssertTrue(live.buttons["Session, active"].firstMatch.waitForExistence(timeout: 20))
        keep(live, "bar-session-dark")
    }

    func testTheChooserWithTheLargestText() {
        let app = launch("none", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let home = app.buttons["Home"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 20))
        home.tap()
        XCTAssertTrue(app.staticTexts["Choose your home"].waitForExistence(timeout: 10))
        keep(app, "choose-largest")
        let wall = app.buttons["Gym Boulder Room"]
        for _ in 0..<4 where !wall.isHittable {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(wall.isHittable)
        keep(app, "choose-largest-walls")
    }

    func testAPublicHomeWallOpensReadOnly() {
        openPublicHome("public-home-light")
    }

    func testAPublicHomeWallInTheDark() {
        XCUIDevice.shared.appearance = .dark
        openPublicHome("public-home-dark")
    }

    /// The sheet over Browse: its button comes with the instance's answer, which was never asked for once.
    func testAPublicWallFromBrowseOffersRequestAccess() {
        let app = launch("none,public")
        let wall = app.buttons["Cellar Board"].firstMatch
        XCTAssertTrue(wall.waitForExistence(timeout: 20))
        for _ in 0..<6 where !wall.isHittable {
            app.swipeUp(velocity: .slow)
        }
        wall.tap()
        XCTAssertTrue(app.buttons["Done"].firstMatch.waitForExistence(timeout: 10), "the sheet did not open")
        XCTAssertTrue(app.buttons["Request access"].waitForExistence(timeout: 10), "no way to ask for access")
        XCTAssertFalse(app.buttons["Edit holds"].exists, "a visitor cannot edit")
        keep(app, "browse-public-wall")
    }

    /// The stack is the same before and after, so the page has to be drawn anew.
    func testHomeOpensAsAMembersOnceTheReaderIsOne() {
        let app = launch("home,public,joined")
        let home = app.buttons["Home"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 20))
        home.tap()
        XCTAssertTrue(app.staticTexts["You are a member of this wall."].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Edit holds"].exists, "still the visitor's page")
        home.tap()
        XCTAssertTrue(app.buttons["Edit holds"].waitForExistence(timeout: 10), "the page stayed the visitor's")
        XCTAssertFalse(app.staticTexts["You are a member of this wall."].exists)
    }

    /// The same page as a member's has "New boulder"; a visitor's has not.
    func testOnlyAMemberGetsNewBoulder() {
        for (samples, isMember) in [("home", true), ("home,public", false)] {
            let app = launch(samples, ["-bwWallPage", "boulders"])
            let home = app.buttons["Home"].firstMatch
            XCTAssertTrue(home.waitForExistence(timeout: 20))
            home.tap()
            XCTAssertTrue(app.staticTexts["Boulders"].firstMatch.waitForExistence(timeout: 10))
            XCTAssertEqual(app.buttons["New boulder"].waitForExistence(timeout: 5), isMember, samples)
            XCTAssertEqual(app.buttons["Request access"].exists, !isMember, samples)
            app.terminate()
        }
    }

    func testTheChooserWithPublicWalls() {
        openPublicChooser("choose-public-light", [])
    }

    func testTheChooserWithPublicWallsAndTheLargestText() {
        openPublicChooser(
            "choose-public-largest",
            ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
    }

    func testTheSessionInAGymLeadsToTheGym() {
        let app = launch("session,gym,gyms")
        let session = app.buttons["Session, active"].firstMatch
        XCTAssertTrue(session.waitForExistence(timeout: 20))
        session.tap()
        let go = app.buttons["Go to gym"]
        XCTAssertTrue(go.waitForExistence(timeout: 10))
        keep(app, "session-gym")
        go.tap()
        XCTAssertTrue(go.waitForNonExistence(timeout: 10))
        // The gym's walls are on its Info page.
        app.turnGym(to: "Info")
        let wall = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Spray wall'"))
        XCTAssertTrue(wall.firstMatch.waitForExistence(timeout: 10), "the gym's page is not shown")
        keep(app, "gym-page")
    }

    private func openPublicHome(_ picture: String) {
        let app = launch("home,public")
        let home = app.buttons["Home"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 20))
        home.tap()
        let request = app.buttons["Request access"]
        XCTAssertTrue(request.waitForExistence(timeout: 10), "not the visitor's page")
        XCTAssertTrue(app.staticTexts["Wide"].firstMatch.exists)
        XCTAssertFalse(app.buttons["Sign in to invite climbers"].exists, "the reader is signed in")
        XCTAssertFalse(app.buttons["Edit holds"].exists, "a visitor cannot edit")
        XCTAssertTrue(home.isSelected)
        keep(app, picture)
        app.buttons["Browse"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Home walls"].waitForExistence(timeout: 10))
        XCTAssertFalse(request.exists)
        home.tap()
        XCTAssertTrue(request.waitForExistence(timeout: 10), "Home did not open the wall again")
        XCTAssertTrue(home.isSelected)
    }

    private func openPublicChooser(_ picture: String, _ more: [String]) {
        let app = launch("none,public", more)
        let home = app.buttons["Home"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 20))
        home.tap()
        XCTAssertTrue(app.staticTexts["Choose your home"].waitForExistence(timeout: 10))
        let next = app.buttons["More public walls"]
        XCTAssertTrue(next.waitForExistence(timeout: 10))
        // All of the button above the bar, not only enough of it to be tapped.
        let bar = app.buttons["Hide navigation bar"]
        for _ in 0..<6 where !next.isHittable || next.frame.maxY > bar.frame.minY {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(next.isHittable)
        XCTAssertTrue(app.buttons["Barn Wall"].exists)
        keep(app, picture)
    }

    func testAGymIsChosenAndHomeOpensIt() {
        let app = launch("none,gyms")
        let home = app.buttons["Home"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 20))
        home.tap()
        let gym = app.buttons["Boulder Gym"]
        XCTAssertTrue(gym.waitForExistence(timeout: 10))
        for _ in 0..<6 where !gym.isHittable {
            app.swipeUp(velocity: .slow)
        }
        keep(app, "choose-gyms")
        gym.tap()
        // The gym's address is on its Info page.
        app.turnGym(to: "Info")
        let address = app.staticTexts["Hallenstraße 4, 80331 Munich"]
        XCTAssertTrue(address.waitForExistence(timeout: 10), "the gym did not open")
        XCTAssertTrue(home.isSelected)
        keep(app, "gym-home")
        app.buttons["Browse"].firstMatch.tap()
        XCTAssertTrue(address.waitForNonExistence(timeout: 10))
        home.tap()
        app.turnGym(to: "Info")
        XCTAssertTrue(address.waitForExistence(timeout: 10), "Home did not open the gym again")
        XCTAssertTrue(home.isSelected)
    }

    func testAGymIsPickedInTheProfile() {
        let app = launch("none,gyms", ["-bwInitialTab", "profile", "-bwProfileSection", "app"])
        let pick = app.buttons["Pick a public wall or a gym"]
        XCTAssertTrue(pick.waitForExistence(timeout: 20))
        pick.tap()
        let gym = app.buttons["Blockhaus"]
        XCTAssertTrue(gym.waitForExistence(timeout: 10))
        keep(app, "profile-pick")
        for _ in 0..<6 where !gym.isHittable {
            app.swipeUp(velocity: .slow)
        }
        gym.tap()
        XCTAssertTrue(gym.waitForNonExistence(timeout: 10), "the sheet did not close")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", "Blockhaus", "Blockhaus"))
            .firstMatch.waitForExistence(timeout: 10), "the card does not say it")
        keep(app, "profile-gym")
    }

    func testTheProfileCard() {
        let app = launch("none", ["-bwInitialTab", "profile", "-bwProfileSection", "app"])
        XCTAssertTrue(app.staticTexts["Home in the bar below opens it with one tap."].waitForExistence(timeout: 20))
        keep(app, "profile-card")
    }

    private func launch(_ samples: String, _ more: [String] = []) -> XCUIApplication {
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

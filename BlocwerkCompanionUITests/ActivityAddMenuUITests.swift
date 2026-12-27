import XCTest

/// The "+" on the Activity tab: its entries from top to bottom, without a session and with one.
@MainActor
final class ActivityAddMenuUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testStartSessionComesFirst() {
        let app = openMenu([])
        assertOrder(["Start session", "Log by grade", "Log a past session", "Hangboard", "Pull-ups"], in: app)
        XCTAssertFalse(app.buttons["Go to session"].exists || app.buttons["End session"].exists)
        keep(app, "add-menu")
    }

    func testGoToSessionComesFirstAndEndSessionLast() {
        let app = openMenu(["-bwActivitySession", "YES"])
        assertOrder(["Go to session", "Log by grade", "Log a past session", "Hangboard", "Pull-ups", "End session"], in: app)
        XCTAssertFalse(app.buttons["Start session"].exists)
        keep(app, "add-menu-session")
    }

    func testLogAPastSessionOpensItsForm() {
        let app = openMenu([])
        let past = app.buttons["Log a past session"]
        XCTAssertTrue(past.waitForExistence(timeout: 5))
        past.tap()
        XCTAssertTrue(app.buttons["Next: add climbs"].waitForExistence(timeout: 5), "the past session's form is missing")
        keep(app, "add-menu-past-form")
    }

    /// Pictures of the open menu: light, dark and largest text, without a session and with one.
    func testMenuPictures() {
        let looks: [(String, [String])] = [
            ("light", []),
            ("dark", []),
            ("largest", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]),
        ]
        defer { XCUIDevice.shared.appearance = .light }
        for (look, args) in looks {
            XCUIDevice.shared.appearance = look == "dark" ? .dark : .light
            for (state, more) in [("idle", []), ("session", ["-bwActivitySession", "YES"])] {
                let app = openMenu(args + more)
                XCTAssertTrue(app.buttons["Hangboard"].waitForExistence(timeout: 5))
                RunLoop.current.run(until: Date().addingTimeInterval(1))
                keep(app, "menu-\(state)-\(look)")
                app.terminate()
            }
        }
    }

    private func openMenu(_ more: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "activity",
            "-bwActivityFixtures", "YES",
        ] + more
        app.launch()
        let add = app.buttons["Add training or session"]
        XCTAssertTrue(add.waitForExistence(timeout: 20))
        add.tap()
        return app
    }

    private func assertOrder(_ names: [String], in app: XCUIApplication) {
        for name in names {
            XCTAssertTrue(app.buttons[name].waitForExistence(timeout: 5), "\(name) is missing")
        }
        // The menu grows as it opens.
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        let shown = names.sorted { app.buttons[$0].frame.minY < app.buttons[$1].frame.minY }
        XCTAssertEqual(shown, names)
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

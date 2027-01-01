import XCTest

/// Gyms on the Walls tab (`-bwTabSamples gyms`): finding one, and the session a tapped grade asks for.
@MainActor
final class GymUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testClimbingNowKeepsTheGradeAndLogsWithoutAQuestionAfterwards() {
        let app = launch("gyms")
        openGym(in: app)
        keep(app, "gym-page")
        tapGrade("6B", in: app)
        XCTAssertTrue(app.buttons["Climbing now"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Log a past session"].exists)
        keep(app, "gym-asks")
        app.buttons["Climbing now"].tap()
        XCTAssertTrue(app.staticTexts["How did it go?"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["6B"].isSelected, "the grade was let go")
        keep(app, "gym-picked")
        tapSend(in: app)
        XCTAssertTrue(app.staticTexts["Logged 6B · Send"].waitForExistence(timeout: 5))
        keep(app, "gym-logged")
        tapGrade("6C", in: app)
        XCTAssertTrue(app.staticTexts["How did it go?"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Climbing now"].exists, "asked again")
    }

    func testCancelLogsNothing() {
        let app = launch("gyms")
        openGym(in: app)
        tapGrade("6B", in: app)
        let cancel = app.buttons["Cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        cancel.tap()
        XCTAssertTrue(app.staticTexts["Which grade?"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Send"].isEnabled)
        tapGrade("6B", in: app)
        XCTAssertTrue(app.buttons["Climbing now"].waitForExistence(timeout: 5), "not asked a second time")
    }

    func testASessionElsewhereIsNamedBeforeItIsEnded() {
        let app = launch("gyms,session")
        openGym(in: app)
        tapGrade("6B", in: app)
        XCTAssertTrue(app.staticTexts["You're in a session at Wide."].waitForExistence(timeout: 5))
        keep(app, "gym-elsewhere")
        app.buttons["End it and start here"].tap()
        XCTAssertTrue(app.staticTexts["You're in a session here"].waitForExistence(timeout: 5))
    }

    func testAnOpenSessionHereAsksNothing() {
        let app = launch("gyms,session,gym")
        openGym(in: app)
        XCTAssertTrue(app.staticTexts["You're in a session here"].exists)
        keep(app, "gym-here")
        tapGrade("6B", in: app)
        XCTAssertTrue(app.staticTexts["How did it go?"].waitForExistence(timeout: 5))
        // The page has its own "Log a past session" button: the sheet's question is told by its start.
        XCTAssertFalse(app.buttons["Climbing now"].exists)
    }

    /// The rating comes alone, and the next grade asks again.
    func testEndingTheSessionWithAGradePickedAsksNothing() {
        let app = launch("gyms")
        openGym(in: app)
        tapGrade("6B", in: app)
        let start = app.buttons["Climbing now"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        XCTAssertTrue(app.staticTexts["How did it go?"].waitForExistence(timeout: 5))
        let session = app.buttons["Go to session"]
        for _ in 0..<5 where !session.isHittable {
            app.swipeDown(velocity: .slow)
        }
        session.tap()
        let end = app.buttons["End session"].firstMatch
        XCTAssertTrue(end.waitForExistence(timeout: 5))
        for _ in 0..<5 where !end.isHittable {
            app.swipeUp()
        }
        end.tap()
        XCTAssertTrue(app.staticTexts["End this session?"].waitForExistence(timeout: 5))
        app.buttons.matching(identifier: "End session").allElementsBoundByIndex.last { $0.isHittable }?.tap()
        XCTAssertTrue(app.staticTexts["Session ended"].waitForExistence(timeout: 5), "the rating did not come")
        XCTAssertFalse(app.buttons["Climbing now"].exists, "asked without a tap")
        keep(app, "gym-ended")
        app.swipeDown(velocity: .fast)
        XCTAssertTrue(app.staticTexts["Session ended"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Which grade?"].waitForExistence(timeout: 5), "the grade stayed picked")
        XCTAssertFalse(app.buttons["Climbing now"].exists, "asked without a tap")
        tapGrade("6C", in: app)
        XCTAssertTrue(app.buttons["Climbing now"].waitForExistence(timeout: 5), "the next grade did not ask")
    }

    /// `logging`: a past session is open in the sample gym, so in another gym the start is refused and the page asks what
    /// to do.
    func testAStartWhileLoggingAsksBeforeStarting() {
        let app = launch("gyms,logging")
        openGyms(in: app)
        let other = gym("Blockhaus", in: app)
        for _ in 0..<3 where !other.isHittable {
            app.swipeUp(velocity: .slow)
        }
        other.tap()
        tapGrade("6B", in: app)
        let start = app.buttons["Climbing now"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        XCTAssertTrue(app.staticTexts["Start a session now?"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Finish ' AND label ENDSWITH ' and start now'")).firstMatch.exists)
        XCTAssertTrue(app.buttons["Keep logging"].exists)
        keep(app, "gym-start-now")
        app.buttons["Keep logging"].tap()
        XCTAssertTrue(app.staticTexts["Start a session now?"].waitForNonExistence(timeout: 5))
    }

    /// The grade pad of the gym with the open past session logs into it: no session is asked for.
    func testAGradeInTheGymOfAPastSessionAsksNothing() {
        let app = launch("gyms,logging")
        openGym(in: app)
        tapGrade("6B", in: app)
        XCTAssertFalse(app.buttons["Climbing now"].waitForExistence(timeout: 2), "a session was asked for")
        XCTAssertTrue(app.staticTexts["How did it go?"].waitForExistence(timeout: 5))
    }

    func testAFailedStartSaysSoInTheSheet() {
        let app = launch("gyms,failing")
        openGym(in: app)
        tapGrade("6B", in: app)
        let start = app.buttons["Climbing now"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        let said = app.staticTexts["Could not start the session. Check your connection and try again."]
        XCTAssertTrue(said.waitForExistence(timeout: 5))
        XCTAssertTrue(start.isEnabled)
        keep(app, "gym-start-failed")
    }

    func testAPastSessionInTheGymOpensAtOnceAndDropsTheGrade() {
        let app = launch("gyms")
        openGym(in: app)
        tapGrade("6B", in: app)
        XCTAssertTrue(app.buttons["Climbing now"].waitForExistence(timeout: 5))
        // The page behind has a button of the same name: the sheet's is the one in front.
        let past = app.buttons.matching(identifier: "Log a past session").allElementsBoundByIndex.last { $0.isHittable }
        XCTAssertNotNil(past)
        past?.tap()
        let next = app.buttons["Next"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        keep(app, "gym-past-times")
        next.tap()
        XCTAssertTrue(app.buttons["Logging"].firstMatch.waitForExistence(timeout: 10), "the session did not open")
        XCTAssertFalse(app.staticTexts["How did it go?"].exists, "the grade is dropped, not logged")
    }

    func testTheListIsSearchedAndTheClimbsAndWallsAreBelowThePad() {
        let app = launch("gyms")
        XCTAssertTrue(app.buttons["Gyms"].waitForExistence(timeout: 20))
        keep(app, "gym-mywalls")
        openGyms(in: app)
        keep(app, "gym-list")
        let field = app.textFields["Search by name"]
        field.tap()
        field.typeText("block")
        XCTAssertTrue(gym("Boulder Gym", in: app).waitForNonExistence(timeout: 5))
        XCTAssertTrue(gym("Blockhaus", in: app).exists)
        keep(app, "gym-search")
        gym("Blockhaus", in: app).tap()
        XCTAssertTrue(app.buttons["6B"].waitForExistence(timeout: 5))
        keep(app, "gym-toplogger")
        app.turnGym(to: "Info")
        let more = app.buttons["Show more"]
        for _ in 0..<5 where !more.isHittable {
            app.swipeUp(velocity: .slow)
        }
        keep(app, "gym-climbs")
        app.buttons["Delete the 6B climb"].firstMatch.tap()
        let delete = app.buttons["Delete 6B · Send"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        keep(app, "gym-delete")
        delete.tap()
        XCTAssertTrue(delete.waitForNonExistence(timeout: 5))
        app.swipeUp()
        app.swipeUp()
        XCTAssertTrue(gym("Spray wall", in: app).exists)
        keep(app, "gym-walls")
    }

    func testThePageAndTheSheetWithTheLargestText() {
        let app = launch("gyms,session", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        openGym(in: app)
        keep(app, "gym-page-largest")
        tapGrade("6B", in: app)
        XCTAssertTrue(app.buttons["End it and start here"].waitForExistence(timeout: 5))
        for _ in 0..<3 where !app.buttons["Cancel"].isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(app.buttons["Cancel"].isHittable)
        keep(app, "gym-asks-largest")
    }

    func testAClimbWithoutSignalWaitsOnTheGymsPage() {
        let app = launch("gyms,session,gym,failing")
        let waiting = keepAClimb(in: app)
        keep(app, "gym-waiting")
        XCUIDevice.shared.appearance = .dark
        defer { XCUIDevice.shared.appearance = .light }
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        keep(app, "gym-waiting-dark")
        waiting.tap()
        XCTAssertTrue(waiting.waitForNonExistence(timeout: 5))
    }

    func testAWaitingClimbWithTheLargestText() {
        let app = launch("gyms,session,gym,failing", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        _ = keepAClimb(in: app)
        keep(app, "gym-waiting-largest")
    }

    /// Logs a climb the instance does not get, and scrolls to it in "Your climbs here"; its delete.
    private func keepAClimb(in app: XCUIApplication) -> XCUIElement {
        openGym(in: app)
        tapGrade("6B", in: app)
        tapSend(in: app)
        let said = app.staticTexts["Kept on this iPhone: 6B · Send. It is sent when there is a connection."]
        XCTAssertTrue(said.waitForExistence(timeout: 5))
        app.turnGym(to: "Info")
        let waiting = app.buttons["Delete the waiting 6B climb"]
        for _ in 0..<12 where !waiting.isHittable {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(waiting.isHittable)
        return waiting
    }

    /// A hidden gym is in no list and no search: its team reaches it here.
    func testTheTeamsOwnGymsStandFirstAndTheHiddenOneOpens() {
        let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        let looks: [(String, XCUIDevice.Appearance, [String])] = [
            ("gym-own-largest", .light, largest), ("gym-own-dark", .dark, []), ("gym-own-light", .light, []),
        ]
        defer { XCUIDevice.shared.appearance = .light }
        for (name, look, more) in looks {
            XCUIDevice.shared.appearance = look
            let app = launch("gyms", ["-bwSectionRole", "team"] + more)
            openGyms(in: app)
            XCTAssertTrue(app.staticTexts["Your gyms"].exists)
            let hidden = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", " · hidden")).firstMatch
            XCTAssertTrue(hidden.waitForExistence(timeout: 5))
            keep(app, name)
            let others = app.staticTexts["Other gyms"]
            for _ in 0..<8 where !others.isHittable {
                app.swipeUp(velocity: .slow)
            }
            XCTAssertTrue(others.isHittable)
            if !more.isEmpty {
                keep(app, "\(name)-others")
                app.terminate()
                continue
            }
            hidden.tap()
            let notice = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "This gym is hidden")).firstMatch
            XCTAssertTrue(notice.waitForExistence(timeout: 5), "the hidden gym did not open")
            keep(app, "\(name)-opened")
            app.terminate()
        }
    }

    private func launch(_ samples: String, _ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwInitialTab", "walls",
            "-bwWallFixtures", "YES", "-bwTabSamples", samples,
        ] + more
        app.launch()
        return app
    }

    private func gym(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func openGyms(in app: XCUIApplication) {
        let gyms = app.buttons["Gyms"]
        XCTAssertTrue(gyms.waitForExistence(timeout: 20))
        gyms.tap()
        XCTAssertTrue(gym("Boulder Gym", in: app).waitForExistence(timeout: 5))
    }

    private func openGym(in app: XCUIApplication) {
        openGyms(in: app)
        let row = gym("Boulder Gym", in: app)
        for _ in 0..<3 where !row.isHittable {
            app.swipeUp(velocity: .slow)
        }
        row.tap()
        // The gym has sections: the pad is folded above them.
        let fold = app.buttons["Not in a section? Log by grade"]
        XCTAssertTrue(fold.waitForExistence(timeout: 10))
        for _ in 0..<14 where !fold.isHittable {
            app.swipeUp(velocity: .slow)
        }
        waitUntilStill(fold)
        fold.tap()
        // In the largest text the grades unfold below the screen, where they are not built yet.
        let grade = app.buttons["6B"]
        for _ in 0..<6 where !grade.waitForExistence(timeout: 1) {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(grade.exists)
    }

    private func tapGrade(_ grade: String, in app: XCUIApplication) {
        let button = app.buttons[grade]
        // The pad is not built while it is scrolled off the top: back down to it first.
        for _ in 0..<5 where !button.waitForExistence(timeout: 1) {
            app.swipeDown(velocity: .slow)
        }
        // A grade scrolled under the top bar counts as hittable too, but the tap lands on the bar.
        let top = app.frame.height * 0.15
        for _ in 0..<5 where button.frame.minY < top {
            app.swipeDown(velocity: .slow)
        }
        // In small steps: at the largest text little of the page shows, and a swipe jumps past the button.
        for _ in 0..<16 where !button.isHittable {
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
            let step: CGFloat = button.frame.midY > app.frame.height * 0.7 ? -120 : 120
            from.press(
                forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: step)), withVelocity: .slow,
                thenHoldForDuration: 0.1)
        }
        waitUntilStill(button)
        button.tap()
    }

    /// A tap on a page that still scrolls only stops it.
    private func waitUntilStill(_ element: XCUIElement) {
        var last = element.frame
        for _ in 0..<20 {
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
            if element.frame == last {
                return
            }
            last = element.frame
        }
    }

    /// On a small iPhone the buttons are below the grades' last rows: a climber scrolls to them first.
    private func tapSend(in app: XCUIApplication) {
        // A sheet's pad stands over the page's own, where no grade is picked.
        let send = app.buttons.matching(NSPredicate(format: "label == 'Send' AND enabled == true")).firstMatch
        for _ in 0..<3 where !send.isHittable {
            app.swipeUp(velocity: .slow)
        }
        send.tap()
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

import XCTest

/// The live view of a hold search on a new wall's page and in Wall Training, with a made-up search. No server.
@MainActor
final class RecognitionUITests: XCTestCase {
    private enum Place: String, CaseIterable {
        case wall, training
    }

    private static let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// Each part in both places, stopped for its picture.
    func testThePartsShowInBothPlaces() {
        for place in Place.allCases {
            for (name, stop, title) in [
                ("1-search", 1.4, "Looking for holds"), ("2-outlines", 5.2, "Tracing outlines"),
                ("3-arrows", 10.6, "Finding pull directions"),
            ] where place == .wall || name != "3-arrows" {
                let app = launch(place, "normal", stop: stop)
                XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 60), "\(place) does not say \(title)")
                settle(2.5)
                keep(app, "\(place)-\(name)")
            }
        }
    }

    /// At the end the view stays until one goes on; then the page is as it was before.
    func testTheEndLeadsOn() {
        for place in Place.allCases {
            let app = launch(place, "normal")
            let button = app.buttons["Look it over"]
            XCTAssertTrue(button.waitForExistence(timeout: 90))
            XCTAssertTrue(app.staticTexts["62 holds found"].exists)
            settle(1)
            keep(app, "\(place)-4-done")
            // Tab bars and the page's end may cover it on a small phone.
            scroll(app, to: button)
            keep(app, "\(place)-4-done-card")
            button.tap()
            XCTAssertTrue(button.waitForNonExistence(timeout: 20), "the live view stayed")
            settle(1)
            keep(app, "\(place)-5-after")
        }
    }

    func testNothingFoundOffersTheWaysOn() {
        for place in Place.allCases {
            let app = launch(place, "nothing")
            XCTAssertTrue(app.staticTexts["No holds found on this photo"].waitForExistence(timeout: 60))
            XCTAssertTrue(app.buttons["Use another photo"].exists)
            keep(app, "\(place)-nothing")
            scroll(app, to: app.buttons["Add holds by hand"])
            keep(app, "\(place)-nothing-card")
        }
    }

    /// The labels' own page offers to start a failed search again.
    func testAFailedSearchInTrainingCanBeStartedAgain() {
        let app = launch(.training, "failed")
        XCTAssertTrue(app.buttons["Detect again"].waitForExistence(timeout: 60))
        keep(app, "training-failed")
    }

    func testAnInstanceWithoutPullDirectionsHasTwoParts() {
        let app = launch(.wall, "nopull")
        XCTAssertTrue(app.staticTexts["You can add pull directions yourself."].waitForExistence(timeout: 90))
        scroll(app, to: app.buttons["Look it over"])
        keep(app, "wall-nopull")
    }

    /// The instance lets the watcher go while it still works on the last directions.
    func testDirectionsStillWorkedOnAreNotCalledMissing() {
        let app = launch(.wall, "late")
        let words = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'are still being worked out.'"))
        XCTAssertTrue(words.firstMatch.waitForExistence(timeout: 120))
        scroll(app, to: app.buttons["Look it over"])
        keep(app, "wall-late")
    }

    func testALostLineIsSaidAndComesBack() {
        let app = launch(.wall, "lost")
        XCTAssertTrue(app.staticTexts["Connection lost"].waitForExistence(timeout: 60))
        keep(app, "wall-lost")
        XCTAssertTrue(app.staticTexts["62 holds found"].waitForExistence(timeout: 60))
    }

    func testTheLargestTextHasRoom() {
        for place in Place.allCases {
            for (name, stop, title) in [("outlines", 5.2 as Double?, "Tracing outlines"), ("done", nil, "62 holds found")] {
                let app = launch(place, "normal", stop: stop, Self.largest)
                let words = app.staticTexts[title]
                XCTAssertTrue(words.waitForExistence(timeout: 90))
                scroll(app, to: name == "done" ? app.buttons["Look it over"] : app.staticTexts["You can leave this page meanwhile."])
                keep(app, "\(place)-largest-\(name)")
            }
        }
    }

    /// On a photo of one's own: `TEST_RUNNER_RECOGNITION_FOLDER` names its folder (see `DebugLaunch.recognition`).
    func testARealPhoto() throws {
        guard let folder = ProcessInfo.processInfo.environment["RECOGNITION_FOLDER"] else {
            throw XCTSkip("no folder given")
        }
        for (name, stop) in [("1-search", 1.4), ("2-boxes", 2.9), ("3-outlines", 5.2), ("4-done", nil)] as [(String, Double?)] {
            let app = launch(.wall, "normal", stop: stop, ["-bwRecognitionFolder", folder])
            let title = app.staticTexts[stop == 1.4 ? "Looking for holds" : "Tracing outlines"]
            XCTAssertTrue((stop == nil ? app.buttons["Look it over"] : title).waitForExistence(timeout: 90))
            settle(2)
            keep(app, "real-\(name)")
        }
    }

    func testABigWall() {
        for run in ["big", "huge"] {
            let app = launch(.wall, run)
            XCTAssertTrue(app.buttons["Look it over"].waitForExistence(timeout: 120))
            settle(1)
            keep(app, "wall-\(run)")
        }
    }

    // MARK: Helpers

    private func launch(_ place: Place, _ run: String, stop: Double? = nil, _ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwRecognition", run] + more
        switch place {
        case .wall:
            app.launchArguments += [
                "-bwInitialTab", "walls", "-bwWallFixtures", "YES", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a",
                "-bwWallPage", "overview", "-bwWallStanding", "photo",
            ]
        case .training:
            app.launchArguments += ["-bwInitialTab", "tools", "-bwOpenTool", "wall-training", "-bwTrainingSample", "YES"]
        }
        if let stop {
            app.launchArguments += ["-bwRecognitionStop", "\(stop)"]
        }
        app.launch()
        if place == .training {
            let project = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Sample wall'")).firstMatch
            XCTAssertTrue(project.waitForExistence(timeout: 60))
            scroll(app, to: project)
            project.tap()
        }
        return app
    }

    private func settle(_ seconds: Double) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }

    /// Wholly between the screen's top and the bottom bar.
    private func scroll(_ app: XCUIApplication, to element: XCUIElement) {
        let bar = app.buttons["Activity"].firstMatch
        for _ in 0..<30 {
            settle(0.4)
            if element.exists, element.frame.minY >= 60, element.frame.maxY <= bar.frame.minY {
                return
            }
            // Small steps, so that what stands above it stays in view.
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
            from.press(
                forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: -130)), withVelocity: .slow,
                thenHoldForDuration: 0.1)
        }
        XCTFail("\(element) did not come into view")
    }

    private func keep(_ app: XCUIApplication, _ name: String) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        (picture.name, picture.lifetime) = (name, .keepAlways)
        add(picture)
    }
}

import XCTest

/// Removing an earlier photo from the gallery's lightbox, as an admin. Sample data, no server. Keeps a picture of each step.
@MainActor
final class GalleryEarlierPhotoUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAnEarlierPhotoIsRemovedForGood() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwWallPage", "details", "-bwOpenGallery", "YES",
        ]
        app.launch()
        XCTAssertTrue(app.staticTexts["1 of 8"].waitForExistence(timeout: 60))
        let remove = app.buttons["Remove photo"].firstMatch
        XCTAssertFalse(remove.exists, "a snapshot is no earlier photo")
        for page in 2...6 {
            app.swipeLeft()
            XCTAssertTrue(app.staticTexts["\(page) of 8"].waitForExistence(timeout: 10))
        }
        XCTAssertTrue(remove.waitForExistence(timeout: 10), "an earlier photo cannot be removed here")
        let date = app.staticTexts.matching(NSPredicate(format: "label CONTAINS ' 2026, '")).firstMatch.label
        keepBoth("lightbox", of: app)

        remove.tap()
        let question = app.staticTexts["Remove this photo?"].firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Earlier photo, \(date)"].exists, "the question names the photo otherwise than the lightbox")
        let undo = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH 'Without this photo it no longer can.'")).firstMatch
        XCTAssertTrue(undo.exists, "that the undo ends is not said")
        keepBoth("question", of: app)
        app.buttons["Cancel"].firstMatch.tap()
        XCTAssertTrue(question.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["6 of 8"].exists, "Cancel left the photo")

        remove.tap()
        XCTAssertTrue(question.waitForExistence(timeout: 10))
        app.buttons.matching(identifier: "Remove photo").allElementsBoundByIndex.last { $0.isHittable }?.tap()
        let note = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'The photo is removed here.'")).firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 10), "what the removal did not reach is not said")
        XCTAssertFalse(app.staticTexts["6 of 8"].exists, "the lightbox stayed open")
        keepBoth("note", of: app)
    }

    private func keepBoth(_ name: String, of app: XCUIApplication) {
        for (suffix, look) in [("light", XCUIDevice.Appearance.light), ("dark", .dark)] {
            XCUIDevice.shared.appearance = look
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            let picture = XCTAttachment(screenshot: app.screenshot())
            picture.name = "\(name)-\(suffix)"
            picture.lifetime = .keepAlways
            add(picture)
        }
        XCUIDevice.shared.appearance = .light
    }
}

import XCTest

/// A wall's 3D scans list a scan whose 3D model waits for confirmation: the screen shows it to scale, lets the reader keep
/// the unsure piece and change the angle, and Looks right confirms it (the fixtures' admin service, no server).
@MainActor
final class ScanProposalUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testTheProposedModelIsShownChangedAndConfirmed() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a", "-bwOpenAdmin", "scan",
        ]
        app.launch()
        let check = app.buttons["Check the 3D model"].firstMatch
        XCTAssertTrue(check.waitForExistence(timeout: 20), "no proposed scan in the list")
        check.tap()

        let outline = app.otherElements.matching(NSPredicate(format: "label BEGINSWITH 'Front view of the wall'")).firstMatch
        XCTAssertTrue(outline.waitForExistence(timeout: 10), "no front view")
        XCTAssertTrue(outline.label.contains("The scan stops at one edge."), outline.label)
        XCTAssertTrue(app.staticTexts["Main surface 3.10 × 2.60 m, 30° overhang"].exists)
        XCTAssertTrue(app.staticTexts["The main wall's top was hardly filmed."].exists)

        let piece = app.switches["Piece 1, 0.90 × 2.00 m: part of the wall?"]
        XCTAssertTrue(piece.exists, "no Part of the wall? switch")
        XCTAssertEqual(piece.value as? String, "0")
        piece.switches.firstMatch.tap()
        XCTAssertEqual(piece.value as? String, "1")

        let angle = app.steppers.firstMatch
        XCTAssertEqual(angle.value as? String, "30 degrees")
        angle.buttons.element(boundBy: 1).tap()
        XCTAssertEqual(angle.value as? String, "31 degrees", "the stepper did not change the angle")

        let confirm = app.buttons["Looks right"]
        for _ in 0..<5 where !confirm.isHittable {
            app.swipeUp()
        }
        confirm.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "The 3D model is the wall's now"))
            .firstMatch.waitForExistence(timeout: 10), "not confirmed")
    }
}

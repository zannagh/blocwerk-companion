import XCTest

/// A tap on a hold of the wall's photo says how many boulders use it; a double tap only zooms and a long press only
/// shows the magnifier.
@MainActor
final class HoldTapUITests: XCTestCase {
    private let hold = CGVector(dx: 0.25, dy: 0.3)
    private let emptyWall = CGVector(dx: 0.4, dy: 0.12)

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testATapTellsAboutTheHoldAndATapBesideItTakesItAway() {
        let photo = openWall()
        photo.coordinate(withNormalizedOffset: hold).tap()
        XCTAssertTrue(says("boulder", on: photo), "the tapped hold is not told about")
        keep("hold-tap")
        photo.coordinate(withNormalizedOffset: emptyWall).tap()
        XCTAssertTrue(says("", on: photo), "the outline stayed after a tap beside the hold")
    }

    func testADoubleTapZoomsAndPicksNothing() {
        let photo = openWall()
        photo.coordinate(withNormalizedOffset: hold).doubleTap()
        settle()
        XCTAssertEqual(value(of: photo), "", "the double tap picked a hold")
        // Zoomed in, the same place shows bare wall and the middle still shows the middle hold.
        photo.coordinate(withNormalizedOffset: hold).tap()
        settle()
        XCTAssertEqual(value(of: photo), "", "the double tap did not zoom")
        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(says("boulder", on: photo), "a tap on the zoomed photo misses its hold")
        keep("hold-tap-zoomed")
    }

    func testALongPressPicksNothing() {
        let photo = openWall()
        photo.coordinate(withNormalizedOffset: hold).press(forDuration: 1)
        settle()
        XCTAssertEqual(value(of: photo), "", "the long press picked a hold")
        photo.coordinate(withNormalizedOffset: hold).tap()
        XCTAssertTrue(says("boulder", on: photo), "a tap after the magnifier does nothing")
    }

    private func openWall() -> XCUIElement {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a",
        ]
        app.launch()
        let photo = app.descendants(matching: .any).matching(identifier: "Wall panel 0,0").firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 20))
        settle()
        return photo
    }

    /// Longer than the wait for a second tap.
    private func settle() {
        RunLoop.current.run(until: Date().addingTimeInterval(1.2))
    }

    private func value(of photo: XCUIElement) -> String {
        photo.value as? String ?? ""
    }

    /// Waits until the photo's value holds the word, or is empty for "".
    private func says(_ word: String, on photo: XCUIElement) -> Bool {
        for _ in 0..<10 {
            let value = value(of: photo)
            if word.isEmpty ? value.isEmpty : value.contains(word) {
                return true
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        }
        return false
    }

    private func keep(_ name: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

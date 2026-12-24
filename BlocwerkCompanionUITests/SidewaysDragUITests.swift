import XCTest

/// Sideways on a boulder's photo: a swipe steps to the next photo, a drag under the magnifier does not, and neither
/// leaves the page. Sample walls, no server.
@MainActor
final class SidewaysDragUITests: XCTestCase {
    private let wall = "5c97d764-de30-4729-876a-057113711c6a"
    private let onePhoto = "7ec12dff-470d-4173-a9fd-e5addb1db58c"
    private let twoPhotos = "745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testMagnifierDraggedRight() { staysPut(hold: 0.9, velocity: .slow) }
    func testQuickRightNoPhotoToTheLeft() { staysPut(hold: 0.01, velocity: .fast) }
    func testDefaultRightNoPhotoToTheLeft() { staysPut(hold: 0.01, velocity: .default) }

    func testMagnifierDraggedRightWithAPhotoToTheLeft() {
        let photo = openLastOfTwo()
        let last = photo.label
        drag(photo, hold: 0.9, velocity: .slow)
        assertOnPage()
        XCTAssertEqual(photo.label, last, "a drag under the magnifier stepped to the next photo")
    }

    /// Right on the last photo leads to the one on its left; on the first one there is none.
    func testQuickRightWithAPhotoToTheLeft() {
        let photo = openLastOfTwo()
        let last = photo.label
        drag(photo, hold: 0.01, velocity: .fast)
        assertOnPage()
        XCTAssertNotEqual(photo.label, last, "the swipe did not step to the left photo")
        drag(photo, hold: 0.01, velocity: .fast)
        assertOnPage()
    }

    /// The first movement is most of the way: it counts from where the finger came down.
    func testAShortFastFlickStepsToo() {
        let photo = openLastOfTwo()
        let last = photo.label
        drag(photo, hold: 0.01, velocity: XCUIGestureVelocity(5000), by: 90)
        assertOnPage()
        XCTAssertNotEqual(photo.label, last, "the flick did not step to the left photo")
    }

    private func staysPut(hold: TimeInterval, velocity: XCUIGestureVelocity) {
        let photo = open(onePhoto)
        drag(photo, hold: hold, velocity: velocity)
        assertOnPage()
        XCTAssertEqual(photo.frame.minX, 16, accuracy: 2, "the page hangs sideways")
    }

    private func assertOnPage() {
        XCTAssertTrue(XCUIApplication().buttons["Attempt"].exists, "the page went back")
    }

    /// To the right, off the left edge, where the system's own swipe back begins.
    private func drag(_ photo: XCUIElement, hold: TimeInterval, velocity: XCUIGestureVelocity, by way: CGFloat = 200) {
        let from = photo.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.6))
        from.press(
            forDuration: hold, thenDragTo: from.withOffset(CGVector(dx: way, dy: 0)), withVelocity: velocity, thenHoldForDuration: 0.02)
        settle()
    }

    private func openLastOfTwo() -> XCUIElement {
        let photo = open(twoPhotos)
        let app = XCUIApplication()
        for _ in 0..<3 where app.buttons["Panel to the right"].exists {
            app.buttons["Panel to the right"].tap()
            settle()
        }
        XCTAssertTrue(app.buttons["Panel to the left"].exists, "no photo to the left")
        return photo
    }

    private func open(_ boulder: String) -> XCUIElement {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwOpenWall", wall, "-bwOpenBoulder", boulder,
        ]
        app.launch()
        let photo = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Wall panel")).firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 20))
        settle()
        return photo
    }

    private func settle() {
        RunLoop.current.run(until: Date().addingTimeInterval(1.2))
    }
}

import XCTest

/// A drag that starts on a wall's photo scrolls the page; a press and hold shows the magnifier instead, and the page
/// holds still until the finger is up. Sample walls, no server.
@MainActor
final class MagnifierScrollUITests: XCTestCase {
    private let wall = "5c97d764-de30-4729-876a-057113711c6a"
    private let boulder = "7ec12dff-470d-4173-a9fd-e5addb1db58c"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testADragOnTheBoulderPhotoScrolls() {
        let photo = openBoulder()
        drag(photo, forDuration: 0.02, velocity: .default)
        XCTAssertLessThan(photo.frame.minY, start - 60, "a drag on the photo does not scroll the page")
    }

    func testASlowDragOnTheBoulderPhotoScrolls() {
        let photo = openBoulder()
        drag(photo, forDuration: 0.02, velocity: .slow)
        XCTAssertLessThan(photo.frame.minY, start - 60, "a slow drag on the photo does not scroll the page")
    }

    /// So fast that the first movement is longer than the sideways swipe's start.
    func testAFastFlickOnTheBoulderPhotoScrolls() {
        let photo = openBoulder()
        photo.swipeUp(velocity: XCUIGestureVelocity(5000))
        settle()
        XCTAssertLessThan(photo.frame.minY, start - 60, "a fast flick on the photo does not scroll the page")
    }

    func testTheMagnifierHoldsThePageAndLetsItGo() {
        let photo = openBoulder()
        drag(photo, forDuration: 0.9, velocity: .slow)
        XCTAssertEqual(photo.frame.minY, start, accuracy: 2, "the page moved under the magnifier")
        drag(photo, forDuration: 0.02, velocity: .default)
        XCTAssertLessThan(photo.frame.minY, start - 60, "the page is locked after the magnifier")
    }

    func testAZoomedPhotoMovesInsteadOfThePage() {
        let photo = openBoulder()
        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5)).doubleTap()
        settle()
        drag(photo, forDuration: 0.02, velocity: .default)
        XCTAssertEqual(photo.frame.minY, start, accuracy: 2, "the page moved under a zoomed photo")
    }

    /// The fingers stop just short of the whole photo: it counts as whole, so the page scrolls again.
    func testAfterAPinchAlmostAllTheWayOutThePageScrolls() {
        let photo = openBoulder()
        photo.pinch(withScale: 2.5, velocity: 2)
        settle()
        photo.pinch(withScale: 0.2, velocity: -2)
        settle()
        drag(photo, forDuration: 0.02, velocity: .default)
        XCTAssertLessThan(photo.frame.minY, start - 60, "after the pinch out a drag does not scroll the page")
    }

    func testASidewaysSwipeStepsToTheNextPhoto() {
        let photo = openBoulder("745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e")
        let label = photo.label
        let toTheRight = XCUIApplication().buttons["Panel to the right"].exists
        UITestSwipes.sideways(from: photo, by: toTheRight ? -140 : 140)
        settle()
        XCTAssertNotEqual(photo.label, label, "a sideways swipe stays on the photo")
    }

    /// The sample wall's page is hardly longer than the screen, so it moves only a little.
    func testADragOnTheWallPhotoScrolls() {
        let photo = open([], label: "Wall panel 0,0")
        drag(photo, forDuration: 0.02, velocity: .default)
        XCTAssertLessThan(photo.frame.minY, start - 30, "a drag on the wall's photo does not scroll the page")
    }

    private var start: CGFloat = 0

    private func openBoulder(_ id: String? = nil) -> XCUIElement {
        open(["-bwOpenBoulder", id ?? boulder], label: "Wall panel")
    }

    private func open(_ arguments: [String], label: String) -> XCUIElement {
        let app = XCUIApplication()
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwInitialTab", "walls", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwOpenWall", wall,
        ] + arguments
        app.launch()
        let photo = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 20))
        settle()
        start = photo.frame.minY
        return photo
    }

    /// 120 points up, from the lower part of the photo. The finger's end is held, so no swing of the page is measured.
    private func drag(_ photo: XCUIElement, forDuration duration: TimeInterval, velocity: XCUIGestureVelocity) {
        let from = photo.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.7))
        from.press(
            forDuration: duration, thenDragTo: from.withOffset(CGVector(dx: 0, dy: -120)), withVelocity: velocity, thenHoldForDuration: 0.2)
        settle()
    }

    private func settle() {
        RunLoop.current.run(until: Date().addingTimeInterval(1.2))
    }
}

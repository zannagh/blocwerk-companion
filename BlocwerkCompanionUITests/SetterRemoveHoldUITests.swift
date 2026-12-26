import XCTest

/// Setting on a low photo (twice as wide as high): a picked hold can be taken out of the boulder again, also zoomed in.
@MainActor
final class SetterRemoveHoldUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testZoomedInOnThePage() { removes(CGVector(dx: 0.5, dy: 0.5), ["-bwPanelZoom", "3.5"], picture: "bin-zoomed") }

    func testZoomedInInFullScreen() {
        removes(CGVector(dx: 0.5, dy: 0.5), ["-bwPanelZoom", "3.5", "-bwFullScreen", "YES"], picture: "bin-zoomed-full")
    }

    /// The lower right hold: the menu reaches to where the arrow and the full screen button stand.
    func testTheWholePhoto() { removes(CGVector(dx: 0.75, dy: 0.7), [], picture: "bin-whole") }

    private func removes(_ hold: CGVector, _ more: [String], picture: String) {
        let photo = open(more)
        XCTAssertTrue(says("6 selected"))
        // Read before the menu is open: then more elements carry the photo's name.
        let frame = photo.frame, line = countLine.frame
        XCTAssertTrue(arrow.isHittable)
        photo.coordinate(withNormalizedOffset: hold).tap()
        let bin = app.buttons["Remove from boulder"]
        XCTAssertTrue(bin.waitForExistence(timeout: 5), "no bin")
        keep(picture)
        XCTAssertTrue(frame.contains(bin.frame), "the bin \(bin.frame) is cut off by \(frame)")
        XCTAssertGreaterThanOrEqual(bin.frame.width, 43.5, "only the symbol takes taps")
        XCTAssertFalse(arrow.exists && arrow.isHittable, "the arrow lies over the menu")
        XCTAssertEqual(countLine.frame.minY, line.minY, accuracy: 1, "the page moved when the menu opened")
        // Beside the symbol, still on the red circle.
        bin.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.5)).tap()
        XCTAssertTrue(says("5 selected"), "the hold is still in the boulder")
        XCTAssertTrue(arrow.waitForExistence(timeout: 5) && arrow.isHittable, "the arrow did not come back")
    }

    /// The last one: in full screen the page behind has the same.
    private var arrow: XCUIElement { last(app.buttons.matching(identifier: "Panel to the right")) }

    private var countLine: XCUIElement {
        last(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "tap a hold to choose")))
    }

    private func last(_ query: XCUIElementQuery) -> XCUIElement {
        query.allElementsBoundByIndex.last(where: \.isHittable) ?? query.firstMatch
    }

    private func open(_ more: [String]) -> XCUIElement {
        app.launchArguments = [
            "-activeInstance", "https://blocwerk.invalid", "-bwAuthStub", "signedIn", "-bwWallFixtures", "YES",
            "-bwInitialTab", "walls", "-bwOpenWall", "5c97d764-de30-4729-876a-057113711c6a",
            "-bwOpenBoulder", "745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e", "-bwOpenSetter", "revise",
        ] + more
        app.launch()
        let photos = app.descendants(matching: .any).matching(identifier: "Wall panel 0,0")
        XCTAssertTrue(photos.firstMatch.waitForExistence(timeout: 60))
        RunLoop.current.run(until: Date().addingTimeInterval(2))
        for _ in 0..<5 {
            // The photo's own frame, not that of the zoomed picture in it.
            if let photo = photos.allElementsBoundByIndex.last(where: {
                abs($0.frame.width - 2 * $0.frame.height) < 3 && $0.frame.width <= app.frame.width
                    && $0.isHittable && $0.frame.maxY < app.frame.height * 0.85
            }) {
                return photo
            }
            app.swipeUp(velocity: .slow)
            RunLoop.current.run(until: Date().addingTimeInterval(1))
        }
        XCTFail("the photo cannot be reached")
        return photos.firstMatch
    }

    private func says(_ start: String) -> Bool {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch.waitForExistence(timeout: 5)
    }

    private func keep(_ name: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

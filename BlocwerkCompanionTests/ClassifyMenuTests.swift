import CoreGraphics
import Testing
@testable import Blocwerk

/// The setter's role menu lies whole inside the part of the photo that is seen.
struct ClassifyMenuTests {
    private let whole = CGRect(x: 0, y: 0, width: 1, height: 1)
    private let photo = CGSize(width: 358, height: 477)

    @Test func itStandsAtTheHoldWhereThereIsRoom() {
        #expect(ClassifyMenu.centre(for: CGPoint(x: 150, y: 200), in: photo, visible: whole) == CGPoint(x: 150, y: 200))
    }

    @Test func atAnEdgeItMovesIn() {
        #expect(ClassifyMenu.centre(for: .zero, in: photo, visible: whole) == CGPoint(x: 92, y: 92))
        #expect(ClassifyMenu.centre(for: CGPoint(x: 358, y: 477), in: photo, visible: whole) == CGPoint(x: 266, y: 385))
    }

    /// Zoomed in, the photo's own edges are far away: what counts is the part that shows.
    @Test func zoomedInItStaysInWhatShows() {
        let size = CGSize(width: 1432, height: 1908)
        let part = CGRect(x: 0.25, y: 0.5, width: 0.25, height: 0.25)
        #expect(ClassifyMenu.centre(for: CGPoint(x: 700, y: 960), in: size, visible: part) == CGPoint(x: 624, y: 1046))
    }

    @Test func aPhotoLowerThanTheMenuHasItInTheMiddle() {
        let low = CGSize(width: 358, height: 179)
        #expect(ClassifyMenu.centre(for: CGPoint(x: 90, y: 20), in: low, visible: whole) == CGPoint(x: 92, y: 89.5))
    }
}

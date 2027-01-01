import CoreGraphics
import Testing

@testable import Blocwerk

/// What a drag on the bar's hide strip means.
struct BarStripDragTests {
    @Test func downFolds() {
        #expect(BarStripDrag.meaning(startX: 200, translation: CGSize(width: 5, height: 40)) == .fold)
    }

    @Test func sidewaysDoesNothing() {
        #expect(BarStripDrag.meaning(startX: 200, translation: CGSize(width: 150, height: 8)) == .nothing)
        #expect(BarStripDrag.meaning(startX: 200, translation: CGSize(width: -150, height: 0)) == .nothing)
        #expect(BarStripDrag.meaning(startX: 200, translation: CGSize(width: 40, height: 40)) == .nothing)
    }

    @Test func inFromTheLeftEdgeGoesBack() {
        #expect(BarStripDrag.meaning(startX: 2, translation: CGSize(width: 300, height: 4)) == .back)
        #expect(BarStripDrag.meaning(startX: 2, translation: CGSize(width: 30, height: 0)) == .nothing)
        #expect(BarStripDrag.meaning(startX: 2, translation: CGSize(width: -100, height: 0)) == .nothing)
    }

    @Test func aShortOrUpwardDragDoesNothing() {
        #expect(BarStripDrag.meaning(startX: 200, translation: CGSize(width: 0, height: 12)) == .nothing)
        #expect(BarStripDrag.meaning(startX: 200, translation: CGSize(width: 0, height: -60)) == .nothing)
    }
}

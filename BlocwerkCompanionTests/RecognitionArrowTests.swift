import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// An arrow that would lie over another hold is shortened, then left out until one zooms in.
struct RecognitionArrowTests {
    @Test(arguments: [(1.0, 1.0), (1.4, 1.0), (1.5, 1.5), (2.9, 2.0), (5.0, 4.0)])
    func arrowsArePlacedOncePerZoomStep(zoom: Double, step: Double) {
        #expect(RecognitionArrow.step(for: zoom) == step)
    }

    /// Holds sit on volumes: an arrow over one is no arrow over another hold.
    @Test func aVolumeIsNotInTheWay() {
        let hold = RecognitionHold(
            id: 1, box: CGRect(x: 0.45, y: 0.45, width: 0.1, height: 0.1), pull: .sure(CGVector(dx: 0, dy: 1)))
        var under = RecognitionHold(id: 2, box: CGRect(x: 0.2, y: 0.2, width: 0.6, height: 0.6), isVolume: true)
        let size = CGSize(width: 300, height: 300)
        #expect(RecognitionLayout(holds: [hold, under], size: size).arrows[1] != nil)
        under.isVolume = false
        #expect(RecognitionLayout(holds: [hold, under], size: size).arrows[1] == nil)
    }

    /// An outline that comes later moves the arrow it would lie under, as if all had been there at once.
    @Test func aLaterOutlinePlacesTheArrowsNearItAnew() {
        let size = CGSize(width: 300, height: 300)
        let upper = RecognitionHold(
            id: 1, box: CGRect(x: 0.4, y: 0.4, width: 0.1, height: 0.1), pull: .sure(CGVector(dx: 0, dy: 1)))
        var lower = RecognitionHold(id: 2, box: CGRect(x: 0.4, y: 0.7, width: 0.1, height: 0.1))
        var layout = RecognitionLayout(holds: [upper, lower], size: size)
        #expect(layout.arrows[1] != nil)
        lower.outline = [CGPoint(x: 0.4, y: 0.52), CGPoint(x: 0.5, y: 0.52), CGPoint(x: 0.45, y: 0.8)]
        layout.update([lower])
        #expect(layout.arrows[1] == nil)
    }

    /// Two holds one above the other: the upper one's arrow has room only once the photo is larger.
    @Test func zoomingInBringsItBack() {
        let down = RecognitionPull.sure(CGVector(dx: 0, dy: 1))
        let upper = RecognitionHold(id: 1, box: CGRect(x: 0.4, y: 0.40, width: 0.05, height: 0.05), pull: down)
        let lower = RecognitionHold(id: 2, box: CGRect(x: 0.4, y: 0.47, width: 0.05, height: 0.05))
        let small = RecognitionLayout(holds: [upper, lower], size: CGSize(width: 300, height: 300))
        let large = RecognitionLayout(holds: [upper, lower], size: CGSize(width: 1200, height: 1200))
        #expect(small.arrows[upper.id] == nil && small.fullArrow(upper) != nil)
        #expect(large.arrows[upper.id] != nil)
    }
}

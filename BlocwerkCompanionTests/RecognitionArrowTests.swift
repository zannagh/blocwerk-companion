import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// An arrow that would lie over another hold is shortened, then left out until one zooms in.
struct RecognitionArrowTests {
    private let measures = RecognitionArrow.Measures(meanRadius: 15)
    private let hold = [CGPoint(x: -15, y: -15), CGPoint(x: 15, y: -15), CGPoint(x: 15, y: 15), CGPoint(x: -15, y: 15)]

    private func fit(neighbourAt y: Double?) -> RecognitionArrow? {
        let other = y.map { y in
            [CGPoint(x: -15, y: y), CGPoint(x: 15, y: y), CGPoint(x: 15, y: y + 20), CGPoint(x: -15, y: y + 20)]
        }
        return RecognitionArrow.fit(
            centre: .zero, outline: hold, direction: CGVector(dx: 0, dy: 1), radius: 30, isUnsure: false,
            measures: measures, others: other.map { [$0] } ?? [])
    }

    private func length(_ arrow: RecognitionArrow?) -> Double? {
        arrow.map { hypot($0.tip.x - $0.start.x, $0.tip.y - $0.start.y) }
    }

    @Test func aFreeArrowHasItsFullLengthOutsideItsHold() {
        let arrow = fit(neighbourAt: nil)
        #expect(arrow?.start.y == 19.5)
        #expect(length(arrow).map { abs($0 - 25.5) < 0.001 } == true)
    }

    @Test func itIsShortenedBeforeANeighbour() {
        let shorter = length(fit(neighbourAt: 39))
        #expect(shorter.map { $0 < 25.5 && $0 >= 10 } == true)
    }

    @Test func itIsLeftOutWhenTheShortestStillLiesOver() {
        #expect(fit(neighbourAt: 28) == nil)
    }

    @Test(arguments: [(1.0, 1.0), (1.4, 1.0), (1.5, 1.5), (2.9, 2.0), (5.0, 4.0)])
    func arrowsArePlacedOncePerZoomStep(zoom: Double, step: Double) {
        #expect(RecognitionArrow.step(for: zoom) == step)
    }

    /// Two holds one above the other: the upper one's arrow has room only once the photo is larger.
    @Test func zoomingInBringsItBack() {
        let down = RecognitionPullGuess.Direction.sure(CGVector(dx: 0, dy: 1))
        let upper = RecognitionHold(id: UUID(), box: CGRect(x: 0.4, y: 0.40, width: 0.1, height: 0.05), pull: down)
        let lower = RecognitionHold(id: UUID(), box: CGRect(x: 0.4, y: 0.47, width: 0.1, height: 0.05))
        let small = RecognitionLayout(holds: [upper, lower], size: CGSize(width: 300, height: 300))
        let large = RecognitionLayout(holds: [upper, lower], size: CGSize(width: 1200, height: 1200))
        #expect(small.arrows[upper.id] == nil && small.fullArrow(upper) != nil)
        #expect(large.arrows[upper.id] != nil)
    }
}

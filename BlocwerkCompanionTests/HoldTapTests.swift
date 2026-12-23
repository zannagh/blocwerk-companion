import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// Which hold a tap picks, as the web's `hold-tap-hit.js` decides it.
struct HoldTapTests {
    private let size = CGSize(width: 1000, height: 500)

    private func picked(_ holds: [HoldsDocumentHold], _ x: Double, _ y: Double) -> UUID? {
        HoldTap(holds).hold(at: CGPoint(x: x, y: y), size: size)?.id
    }

    @Test func theSmallerOfTwoHoldsUnderThePointWins() {
        let large = HoldTapSupport.hold(0.5, 0.5, radius: 0.2), small = HoldTapSupport.hold(0.55, 0.5, radius: 0.05)
        #expect(picked([large, small], 0.55, 0.5) == small.id)
        #expect(picked([small, large], 0.55, 0.5) == small.id)
        #expect(picked([large, small], 0.4, 0.5) == large.id)
    }

    @Test func aHoldOnASmallerOneIsInFrontOfIt() {
        let base = HoldTapSupport.hold(0.5, 0.5, radius: 0.05)
        let upper = HoldTapSupport.hold(0.5, 0.5, radius: 0.08, on: base.id)
        let top = HoldTapSupport.hold(0.5, 0.5, radius: 0.1, on: upper.id)
        #expect(picked([base, upper], 0.5, 0.5) == upper.id)
        #expect(picked([top, base, upper], 0.5, 0.5) == top.id)
    }

    @Test func aTapBesideAHoldPicksItWithinTenPointsOnTheScreen() {
        let hold = HoldTapSupport.hold(0.5, 0.5, shape: HoldTapSupport.square(0.05))
        #expect(picked([hold], 0.559, 0.55) == hold.id)
        #expect(picked([hold], 0.561, 0.55) == nil)
        // Ten points are a larger share of this wide photo's height.
        #expect(picked([hold], 0.55, 0.569) == hold.id)
        #expect(picked([hold], 0.55, 0.571) == nil)
    }

    @Test func theNearestHoldWinsAndEmptyWallPicksNothing() {
        let left = HoldTapSupport.hold(0.4, 0.5, shape: HoldTapSupport.square(0.05))
        let right = HoldTapSupport.hold(0.514, 0.5, shape: HoldTapSupport.square(0.05))
        #expect(picked([left, right], 0.459, 0.45) == right.id)
        #expect(picked([left, right], 0.455, 0.45) == left.id)
        #expect(picked([left, right], 0.9, 0.9) == nil)
        #expect(picked([], 0.5, 0.5) == nil)
    }

    @Test func aFootWithoutOutlineIsASquareAndAHandACircle() {
        #expect(picked([HoldTapSupport.hold(0.5, 0.5, radius: 0.2, category: "Foot")], 0.68, 0.68) != nil)
        #expect(picked([HoldTapSupport.hold(0.5, 0.5, radius: 0.2)], 0.68, 0.68) == nil)
    }

    @Test func aHoldTheUpdateDidNotFindIsNeitherTappedNorABase() {
        let base = HoldTapSupport.hold(0.5, 0.5, radius: 0.2)
        let kept = HoldTapSupport.hold(0.5, 0.5, radius: 0.1, kept: true, on: base.id)
        let upper = HoldTapSupport.hold(0.5, 0.5, radius: 0.05, on: kept.id)
        let tap = HoldTap([base, kept, upper])
        #expect(picked([kept], 0.5, 0.5) == nil)
        #expect(tap.below(upper).map(\.id) == [base.id])
        #expect(tap.above(base).map(\.id) == [upper.id])
    }

    @Test func aLoopInTheDataEnds() {
        let a = UUID(), b = UUID()
        let loop = [HoldTapSupport.hold(0.5, 0.5, id: a, on: b), HoldTapSupport.hold(0.5, 0.5, id: b, on: a)]
        #expect(HoldTap(loop).below(loop[0]).map(\.id) == [b])
        #expect(picked(loop, 0.5, 0.5) != nil)
    }

    @Test func overlapCountsFromThirtyPercentOfTheSmallerHoldAndNotInAStack() {
        let hold = HoldTapSupport.hold(0.5, 0.5, shape: HoldTapSupport.square(0.1))
        // 35 % and 20 % of the small square lie on the large one.
        let much = HoldTapSupport.hold(0.615, 0.5, shape: HoldTapSupport.square(0.05))
        let little = HoldTapSupport.hold(0.5, 0.63, shape: HoldTapSupport.square(0.05))
        let stacked = HoldTapSupport.hold(0.5, 0.5, on: hold.id)
        let tap = HoldTap([hold, much, little, stacked])
        #expect(tap.overlapping(hold).map(\.id) == [much.id])
        #expect(tap.overlapping(much).map(\.id) == [hold.id])
    }

    @Test func aPointOfTheZoomedPhotoIsFoundUnderTheFinger() {
        let base = CGSize(width: 100, height: 50), zoomed = CGSize(width: 200, height: 100)
        let still = ZoomViewport.of(base: base, size: base, offset: .zero)
        #expect(still.share(at: CGPoint(x: 25, y: 10), in: base) == CGPoint(x: 0.25, y: 0.2))
        let panned = ZoomViewport.of(base: base, size: zoomed, offset: CGSize(width: 50, height: 25))
        #expect(panned.share(at: CGPoint(x: 100, y: 50), in: base) == CGPoint(x: 0.5, y: 0.5))
        #expect(panned.share(at: .zero, in: base) == .zero)
    }
}

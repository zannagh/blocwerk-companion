import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// Which hold lies on which in the editor, and which one a tap means there: the web's order.
struct HoldPileTests {
    private let ids = HoldBaseInstance.ids
    private let viewport = StageViewport(photo: CGSize(width: 1000, height: 1000), view: CGSize(width: 1000, height: 1000))

    private func hold(_ index: Int, radius: Double, x: Double = 0.5, on base: Int? = nil) -> EditedHold {
        EditedHold(HoldBaseInstance.hold(ids[index], x: x, radius: radius, on: base.map { ids[$0] }))
    }

    private func tap(_ holds: [EditedHold], x: CGFloat = 500) -> UUID? {
        HoldHitTest.hold(at: CGPoint(x: x, y: 500), in: holds, viewport: viewport)?.id
    }

    @Test func aSmallHoldLiesOnALargeOne_WhateverTheirOrder() {
        let holds = [hold(0, radius: 0.02), hold(1, radius: 0.1)]
        for order in [holds, holds.reversed()] {
            #expect(HoldPile.backToFront(order).map(\.id) == [ids[1], ids[0]])
            #expect(tap(order) == ids[0])
        }
    }

    @Test func whatSitsOnAHoldIsInFrontOfIt_AlsoWhenItIsLarger() {
        let holds = [hold(0, radius: 0.1, on: 1), hold(1, radius: 0.02)]
        #expect(HoldPile.backToFront(holds).map(\.id) == [ids[1], ids[0]])
        #expect(tap(holds) == ids[0])
    }

    /// The lowest hold is the smallest; the middle one was not hit, and still says which of the others is in front.
    @Test func whatLiesBetweenCountsToo() {
        let holds = [hold(0, radius: 0.1, on: 1), hold(1, radius: 0.01, x: 0.56, on: 2), hold(2, radius: 0.02)]
        #expect(tap(holds) == ids[0])
    }

    @Test func twoOfOneSizeKeepTheirPlaces() {
        let holds = [hold(0, radius: 0.05), hold(1, radius: 0.05)]
        #expect(HoldPile.backToFront(holds) == HoldPile.backToFront(holds.reversed()))
    }

    @Test func aLoopInTheDataEndsTheWalk() {
        let holds = [hold(0, radius: 0.1, on: 1), hold(1, radius: 0.05, on: 0), hold(2, radius: 0.02, on: 2)]
        #expect(HoldPile.backToFront(holds).count == 3)
        let pile = HoldPile(holds)
        #expect(pile.wouldLoop(ids[0], on: ids[1]) && pile.wouldLoop(ids[2], on: ids[2]) && !pile.wouldLoop(ids[2], on: ids[0]))
    }

    @Test func whileTheBaseIsAskedForTheHoldItselfIsNotMeant() {
        var state = HoldStageState(holds: [hold(0, radius: 0.02), hold(1, radius: 0.1)], selectedId: ids[0])
        #expect(tap(state.tappable) == ids[0])
        state.isPickingBase = true
        #expect(tap(state.tappable) == ids[1])
    }
}

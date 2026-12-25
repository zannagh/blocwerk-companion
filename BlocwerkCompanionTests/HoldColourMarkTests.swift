import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// Which holds get a "?" for a proposed colour and which a dot for none, on a photo 400 points square.
@MainActor
struct HoldColourMarkTests {
    private static let photo = CGRect(x: 0, y: 0, width: 400, height: 400)

    private func hold(x: Double, radius: Double = 0.05, color: String? = "blue", proposed: Bool = true) -> EditedHold {
        var hold = EditedHold(x: x, y: 0.5, radius: radius)
        hold.color = color
        hold.colorStillProposed = proposed
        return hold
    }

    @Test func aProposedColourGetsAQuestionMarkAndNoColourADot() {
        let asked = hold(x: 0.2)
        let bare = hold(x: 0.5, color: nil, proposed: false)
        let marks = HoldColourMark.placed([asked, bare, hold(x: 0.8, proposed: false)], on: Self.photo)
        #expect(Set(marks.map(\.holdId)) == [asked.id, bare.id])
        let question = marks.first { $0.holdId == asked.id }
        #expect(question?.proposed == "blue")
        // The hold's box is 60...100 across and 180...220 down.
        #expect(question?.frame == HoldHighlightMark.upperRight(of: CGRect(x: 60, y: 180, width: 40, height: 40), size: 12))
        let dot = marks.first { $0.holdId == bare.id }
        #expect(dot?.proposed == nil)
        // On the circle, up and to the left of its middle at 200, 200.
        let spot = 200 - 20 * (0.5).squareRoot()
        #expect(abs((dot?.frame.midX ?? 0) - spot) < 0.001)
        #expect(abs((dot?.frame.midY ?? 0) - spot) < 0.001)
    }

    @Test func noneForASmallHoldAndTheLargerWinsWhereTwoWouldTouch() {
        // 12 and 16 points across.
        #expect(HoldColourMark.placed([hold(x: 0.5, radius: 0.015)], on: Self.photo).isEmpty)
        #expect(HoldColourMark.placed([hold(x: 0.5, radius: 0.02)], on: Self.photo).count == 1)
        let large = hold(x: 0.5, radius: 0.06)
        let near = hold(x: 0.51, radius: 0.04)
        #expect(HoldColourMark.placed([near, large], on: Self.photo).map(\.holdId) == [large.id])
    }

    @Test func noneForThePickedHoldUnderAHighlightOrWithoutOutlines() {
        let picked = hold(x: 0.2)
        let other = hold(x: 0.8)
        var state = HoldStageState(holds: [picked, other], selectedId: picked.id)
        #expect(HoldColourMark.placed(state.colourMarked, on: Self.photo).map(\.holdId) == [other.id])
        state.lit = [other.id: HighlightLook(color: .white, dash: [], sign: .plus)]
        #expect(state.colourMarked.isEmpty)
        state.lit = nil
        state.showsOutlines = false
        state.showsNames = true
        #expect(state.colourMarked.isEmpty)
    }
}

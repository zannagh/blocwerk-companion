import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// Which of two overlapping holds the setter's picker takes, as the web's picker does.
struct PickerOrderTests {
    private func hold(_ radius: Double, on base: UUID? = nil) -> HoldsDocumentHold {
        HoldsDocumentHold(
            id: UUID(), panelId: nil, generation: 0, x: 0.5, y: 0.5, radius: radius, color: nil, category: "Hand",
            handType: nil, onKickboard: false, isVirtual: false, kept: false, stackedOn: base, shape: nil,
            control: nil, holes: nil)
    }

    private func ordered(_ holds: [HoldsDocumentHold]) -> [UUID] {
        HoldPile.backToFront(holds, id: \.id, base: \.stackedOn) { $0.box.width * $0.box.height }.map(\.id)
    }

    @Test func theSmallerOfTwoOverlappingHoldsIsTapped() {
        let small = hold(0.03), large = hold(0.1)
        // The small one comes first from the server; the large one must not cover it.
        #expect(ordered([small, large]) == [large.id, small.id])
        let shown = HoldPile.backToFront([small, large], id: \.id, base: \.stackedOn) { $0.box.width * $0.box.height }
        let size = CGSize(width: 200, height: 100)
        #expect(PickerOverlay.hold(at: CGPoint(x: 100, y: 50), in: size, among: shown)?.id == small.id)
    }

    @Test func aHoldLiesOverWhatItSitsOnEvenWhenItIsTheLarger() {
        let base = hold(0.03)
        let top = hold(0.1, on: base.id)
        #expect(ordered([top, base]) == [base.id, top.id])
    }
}

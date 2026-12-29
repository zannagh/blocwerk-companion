import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// Which of two overlapping holds the setter's picker takes, as the web's picker does.
@MainActor
struct PickerOrderTests {
    private static let panel = WallDocumentPanel(id: UUID(), col: 0, row: 0, generation: 0, sha: nil, type: "image/jpeg")
    private let size = CGSize(width: 200, height: 100)

    private func hold(_ radius: Double, on base: UUID? = nil, kept: Bool = false) -> HoldsDocumentHold {
        HoldsDocumentHold(
            id: UUID(), panelId: Self.panel.id, generation: 0, x: 0.5, y: 0.5, radius: radius, color: nil, category: "Hand",
            handType: nil, onKickboard: false, isVirtual: false, kept: kept, stackedOn: base, shape: nil,
            control: nil, holes: nil)
    }

    /// The holds the picker draws and taps, from the server's order.
    private func pickable(_ holds: [HoldsDocumentHold]) throws -> [HoldsDocumentHold] {
        let grid = WallPanelGrid(panels: [Self.panel], holds: holds)
        return grid.pickable(on: try #require(grid.first))
    }

    private func tapped(_ holds: [HoldsDocumentHold]) -> UUID? {
        PickerOverlay.hold(at: CGPoint(x: 100, y: 50), in: size, among: holds)?.id
    }

    @Test func theSmallerOfTwoOverlappingHoldsIsTapped() throws {
        let small = hold(0.03), large = hold(0.1)
        // The small one comes first from the server; the large one must not cover it.
        let shown = try pickable([small, large])
        #expect(shown.map(\.id) == [large.id, small.id])
        #expect(tapped(shown) == small.id)
    }

    @Test func aHoldLiesOverWhatItSitsOnEvenWhenItIsTheLarger() throws {
        let base = hold(0.03)
        let top = hold(0.1, on: base.id)
        #expect(tapped(try pickable([top, base])) == top.id)
    }

    @Test func aHiddenHoldStillHoldsTheStackTogether() throws {
        let base = hold(0.03)
        let middle = hold(0.05, on: base.id, kept: true)
        let top = hold(0.1, on: middle.id)
        let shown = try pickable([top, middle, base])
        #expect(shown.map(\.id) == [base.id, top.id])
        #expect(tapped(shown) == top.id)
    }
}

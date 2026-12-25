import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// The notch that points a hold's pull direction, on a photo twice as wide as high.
struct HoldPullNotchTests {
    /// The outline is 60 points across and 80 down on a photo of 1000 by 500, its middle at 500, 250.
    private func hold(pull: DocumentPoint?) -> EditedHold {
        let corners: [(Double, Double)] = [(-0.03, -0.08), (0.03, -0.08), (0.03, 0.08), (-0.03, 0.08)]
        return EditedHold(PanelHold(
            id: UUID(), x: 0.5, y: 0.5, radius: 0.04, shapePoints: corners.map { DocumentPoint(dx: $0.0, dy: $0.1) },
            color: "blue", hasProposedColor: false, category: "Hand", material: nil, handType: nil, isOnKickboard: false,
            needsReview: false, isVirtual: false, pull: pull))
    }

    @Test func itsBaseIsOnTheOutlineAndItPointsTheWaySeenOnTheScreen() throws {
        // 300 points across and 400 down: the way (0.6, 0.8), which leaves the outline through its corner, 50 away.
        let pulled = hold(pull: DocumentPoint(dx: 0.3, dy: 0.8))
        let notch = try #require(HoldPullNotch.points(pulled, in: CGSize(width: 1000, height: 500)))
        let expected = [CGPoint(x: 525.59, y: 291.12), CGPoint(x: 534.2, y: 295.6), CGPoint(x: 532.31, y: 286.08)]
        #expect(notch.count == 3)
        for (point, wanted) in zip(notch, expected) {
            #expect(abs(point.x - wanted.x) < 0.001 && abs(point.y - wanted.y) < 0.001, "\(point) is not \(wanted)")
        }
    }

    @Test func noDirectionNoNotch() {
        let size = CGSize(width: 1000, height: 500)
        #expect(HoldPullNotch.points(hold(pull: nil), in: size) == nil)
        #expect(HoldPullNotch.points(hold(pull: DocumentPoint(dx: 0, dy: 0)), in: size) == nil)
    }

    @Test func notchesShowWithTheirLayerOnBrightHoldsBesideThePickedOne() {
        let pulled = hold(pull: DocumentPoint(dx: 0, dy: 0.1))
        let picked = hold(pull: DocumentPoint(dx: 0, dy: 0.1))
        var state = HoldStageState(holds: [pulled, picked, hold(pull: nil)], selectedId: picked.id, showsOutlines: false)
        #expect(state.pulled.isEmpty && state.others.isEmpty)
        state.showsPulls = true
        #expect(state.pulled.map(\.id) == [pulled.id])
        state.lit = [pulled.id: HighlightLook(color: .white, dash: [2, 3], sign: nil, isFaint: true)]
        #expect(state.pulled.isEmpty)
    }
}

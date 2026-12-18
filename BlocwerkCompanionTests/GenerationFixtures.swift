import Foundation
@testable import Blocwerk

/// A boulder's older state for the Then / Now tests: two panels of generation 2 and three holds, one of no panel.
enum GenerationFixtures {
    static let centre = UUID(uuidString: "00000000-0000-4000-8000-0000000000c0")!
    static let right = UUID(uuidString: "00000000-0000-4000-8000-0000000000c1")!
    static let onCentre = UUID(uuidString: "00000000-0000-4000-8000-0000000000a0")!
    static let onRight = UUID(uuidString: "00000000-0000-4000-8000-0000000000a1")!
    static let noPanel = UUID(uuidString: "00000000-0000-4000-8000-0000000000a2")!

    static let panels = [
        WallDocumentPanel(id: right, col: 1, row: 0, generation: 1, sha: String(repeating: "b", count: 64), type: "image/jpeg"),
        WallDocumentPanel(id: centre, col: 0, row: 0, generation: 2, sha: String(repeating: "a", count: 64), type: "image/jpeg"),
    ]

    static func hold(_ id: UUID, panel: UUID?) -> HoldsDocumentHold {
        HoldsDocumentHold(
            id: id, panelId: panel, generation: 2, x: 0.5, y: 0.5, radius: 0.02, color: nil, category: "Hand",
            handType: nil, onKickboard: false, isVirtual: false, kept: false, stackedOn: nil, shape: nil, control: nil,
            holes: nil)
    }

    /// Three holds at generation 2: a start on the centre panel, a top on the right one, and one of no panel that the
    /// answer names no role for.
    static func then(generation: Int? = 2, missing: Int = 0) -> BoulderThen {
        BoulderThen(
            generation: generation,
            holds: [hold(onCentre, panel: centre), hold(onRight, panel: right), hold(noPanel, panel: nil)],
            boulderHolds: [
                BouldersDocumentHold(holdId: onCentre, type: "Start", usage: "HandAndFoot"),
                BouldersDocumentHold(holdId: onRight, type: "Top", usage: "HandOnly"),
            ],
            missingHolds: missing)
    }
}

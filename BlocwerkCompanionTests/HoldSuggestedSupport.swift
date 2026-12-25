import Foundation
import Synchronization
@testable import Blocwerk

/// Holds in one row from left to right, the first four with a proposed colour, so the walk takes them as numbered.
@MainActor
enum HoldSuggestedSupport {
    typealias Save = @Sendable (UUID, PanelHoldBatch) async throws -> PanelHoldOutcome

    static let ids = (0..<5).map { _ in UUID() }

    static func hold(_ index: Int, color: String = "blue", proposed: Bool = true, kind: PanelHoldChange.Kind? = nil) -> PanelHold {
        PanelHold(
            id: ids[index], x: 0.1 + 0.2 * Double(index), y: 0.05, radius: 0.02, shapePoints: nil, color: color,
            hasProposedColor: proposed, category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false,
            isVirtual: false, change: kind.map { PanelHoldChange(kind: $0, text: "\($0)") })
    }

    /// `readAgain`: what the instance has from the second read on, when that is something else.
    static func session(_ holds: [PanelHold], readAgain: [PanelHold]? = nil, save: Save? = nil) async -> HoldEditorSession {
        let reads = Mutex(0)
        let load: @Sendable (UUID) async throws -> [PanelHold] = { _ in
            let isFirst = reads.withLock { $0 += 1; return $0 == 1 }
            return isFirst ? holds : readAgain ?? holds
        }
        let saved: Save = { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(load: load, save: save ?? saved))
        await model.load()
        return HoldEditorSession(model: model, tools: nil)
    }

    /// The walk at the first of the four.
    static func walking(save: Save? = nil) async -> HoldEditorSession {
        let session = await session((0..<4).map { hold($0) } + [hold(4, proposed: false)], save: save)
        session.show(.suggested)
        session.walk(1)
        return session
    }
}

import CoreGraphics
import Foundation
import Synchronization
@testable import Blocwerk

/// A panel of one or two holds for the tests of pull directions, products and marks, and what a save sends of them.
@MainActor
struct HoldDirectionPanel {
    nonisolated static let first = UUID(uuidString: "7A000000-0000-4000-8000-000000000001")!
    nonisolated static let second = UUID(uuidString: "7A000000-0000-4000-8000-000000000002")!

    let session: HoldEditorSession
    let batches: HoldSentBatches

    var model: HoldEditorModel {
        session.model
    }

    nonisolated static func hold(
        _ id: UUID = first, x: Double = 0.5, needsReview: Bool = false, name: String? = nil, pull: DocumentPoint? = nil,
        squeeze: DocumentPoint? = nil, revision: Int? = 3, change: PanelHoldChange? = nil, productId: UUID? = nil,
        markedChanged: Bool? = nil, proposedPull: ProposedPull? = nil
    ) -> PanelHold {
        PanelHold(
            id: id, x: x, y: 0.5, radius: 0.05, shapePoints: nil, color: "blue", hasProposedColor: false, category: "Hand",
            material: nil, handType: nil, isOnKickboard: false, needsReview: needsReview, isVirtual: false, markedChanged: markedChanged, revision: revision,
            pull: pull, productId: productId, squeeze: squeeze, change: change, name: name, proposedPull: proposedPull)
    }

    /// Without `save` every save is answered with no holds; with `readsOnce` the panel cannot be read a second time. The photo
    /// shows at 400 by 800 points.
    static func open(
        _ holds: [PanelHold], readsOnce: Bool = false,
        save: (@Sendable (Int, PanelHoldBatch) throws -> PanelHoldOutcome)? = nil
    ) async -> HoldDirectionPanel {
        let batches = HoldSentBatches()
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in
                let read = batches.reads.withLock { $0 += 1; return $0 }
                if readsOnce, read > 1 {
                    throw URLError(.notConnectedToInternet)
                }
                return holds
            },
            save: { _, batch in
                let count = batches.sent.withLock { $0.append(batch); return $0.count }
                return try save?(count, batch) ?? .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: []))
            }))
        await model.load()
        let session = HoldEditorSession(model: model, tools: nil, store: UserDefaults(suiteName: UUID().uuidString)!)
        session.photoSize = CGSize(width: 400, height: 800)
        return HoldDirectionPanel(session: session, batches: batches)
    }

    /// The batch as it is sent, keys in order.
    static func body(_ batch: PanelHoldBatch) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return String(decoding: try encoder.encode(batch), as: UTF8.self)
    }
}

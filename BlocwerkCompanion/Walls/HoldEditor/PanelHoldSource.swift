import Foundation

/// Where the hold editor reads and saves a panel's holds: the instance, or the fixtures in debug screenshots.
struct PanelHoldSource: Sendable {
    let load: @Sendable (UUID) async throws -> [PanelHold]
    let save: @Sendable (UUID, PanelHoldBatch) async throws -> PanelHoldOutcome

    static func instance(_ client: APIClient, wallId: UUID) -> PanelHoldSource {
        PanelHoldSource(
            load: { try await client.panelHolds(wallId, panelId: $0) },
            save: { try await client.savePanelHolds(wallId, panelId: $0, $1) })
    }

    /// The fixtures' holds of the panel; a save keeps the changes in memory.
    static func fixture(_ data: WallData) -> PanelHoldSource {
        let holds = data.holds?.holds ?? []
        return PanelHoldSource(
            load: { panelId in
                let samples = DebugLaunch.hasHoldChanges
                return holds.filter { $0.panelId == panelId && (samples || !$0.kept) }.enumerated().map { index, hold in
                    var read = PanelHoldSource.panelHold(hold)
                    read.change = samples ? DebugLaunch.holdChange(at: index, kept: hold.kept) : nil
                    return read
                }
            },
            save: { _, batch in
                .saved(PanelHoldSaved(
                    savedIds: Dictionary(uniqueKeysWithValues: batch.added.map { (WallPaths.id($0.clientId), $0.clientId) }),
                    retired: [], holds: []))
            })
    }

    static func panelHold(_ hold: HoldsDocumentHold) -> PanelHold {
        PanelHold(
            id: hold.id, x: hold.x, y: hold.y, radius: hold.radius, shapePoints: hold.shape, color: hold.color,
            hasProposedColor: false, category: hold.category, material: nil, handType: hold.handType,
            isOnKickboard: hold.onKickboard, needsReview: false, isVirtual: hold.isVirtual, pull: hold.pull,
            productId: hold.product, squeeze: hold.squeeze)
    }
}

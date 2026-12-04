import Foundation

/// Which panel a new photo is probably of: the next one in order, unless one old photo is clearly more similar.
enum PanelGuesser {
    /// How far the best old photo must be ahead of the second.
    static let clearLead = 0.15

    /// `distances`: how different the new photo is from each panel's old photo. Only a full set is used: a missing
    /// old photo could be the right one.
    static func guess(plan: PanelPhotoPlan, distances: [PanelCell: Double]) -> PanelGuess? {
        if let similar = mostSimilar(plan: plan, distances: distances) {
            return PanelGuess(cell: similar, reason: plan.draft.answer(for: similar) == nil ? .looks : .repeated)
        }
        return plan.open.first.map { PanelGuess(cell: $0, reason: .order) }
    }

    private static func mostSimilar(plan: PanelPhotoPlan, distances: [PanelCell: Double]) -> PanelCell? {
        let cells = plan.livePlaces.map(\.cell)
        let ranked = cells.compactMap { cell in distances[cell].map { (cell, $0) } }.sorted { $0.1 < $1.1 }
        guard cells.count > 1, ranked.count == cells.count, ranked[0].1 < ranked[1].1 * (1 - clearLead) else {
            return nil
        }
        return ranked[0].0
    }
}

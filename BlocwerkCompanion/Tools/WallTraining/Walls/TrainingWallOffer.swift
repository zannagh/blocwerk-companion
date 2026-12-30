import Foundation

/// `GET …/training/offer`: the panel photos training photos can be made from now; no `generation` when nothing is
/// offered.
struct TrainingWallOffer: Codable, Hashable, Sendable {
    let generation: Int?
    let panels: [TrainingWallPanel]

    /// The panels that have no training photo yet.
    var open: [TrainingWallPanel] {
        panels.filter { $0.projectId == nil }
    }

    /// "The wall", or "Panel 2" where it has several.
    func name(of panelId: UUID) -> String {
        guard panels.count > 1, let index = panels.firstIndex(where: { $0.panelId == panelId }) else {
            return "The wall"
        }
        return "Panel \(index + 1)"
    }
}

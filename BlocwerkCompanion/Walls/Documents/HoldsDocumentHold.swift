import Foundation

/// One hold, in its panel image's normalised space (0...1 on both axes).
struct HoldsDocumentHold: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    /// Its panel; nil for a legacy centre-photo or virtual hold.
    let panelId: UUID?
    let generation: Int
    let x: Double
    let y: Double
    let radius: Double
    /// Its paint colour key (`yellow`, `wood-light`...), if set.
    let color: String?
    /// `Hand`, `Foot`...
    let category: String
    /// `Crimp`, `Jug`..., if set.
    let handType: String?
    let onKickboard: Bool
    /// A virtual hold has no photo of its own; it is drawn dashed.
    let isVirtual: Bool
    /// Kept unconfirmed from an earlier generation: hidden on the wall view, faded on a boulder.
    let kept: Bool
    let stackedOn: UUID?
    /// The outer outline as offsets from the centre.
    let shape: [DocumentPoint]?
    let control: [DocumentPoint]?
    let holes: [[DocumentPoint]]?

    enum CodingKeys: String, CodingKey {
        case id, panelId, generation, x, y, radius, color, category, handType, onKickboard
        case isVirtual = "virtual"
        case kept, stackedOn, shape, control, holes
    }

    var isFoot: Bool {
        category == "Foot"
    }
}

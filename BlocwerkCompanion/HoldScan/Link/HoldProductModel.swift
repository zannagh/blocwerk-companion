import Foundation

/// One 3D shape a wall shows for a hold product: its own, or the one shared by all walls.
struct HoldProductModel: Decodable, Equatable, Sendable {
    /// The hold of the product's set it belongs to; nil for a single hold.
    let setMember: UUID?
    let sha256: String
    let ownOfThisWall: Bool
}

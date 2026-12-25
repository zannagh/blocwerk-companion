import Foundation

/// A wall's border as the instance says it (`GET /api/v1/walls/{w}/border`): one closed line around the part of the
/// centre photo that is the wall.
struct WallBorder: Decodable, Equatable, Sendable {
    /// The photo the line is on; nil for a wall without a centre photo.
    let panelId: UUID?
    /// The line's points, 0..1 of that photo; empty while no border is drawn.
    let points: [DocumentPoint]
    /// Only the wall's admins change it.
    let canEdit: Bool
}

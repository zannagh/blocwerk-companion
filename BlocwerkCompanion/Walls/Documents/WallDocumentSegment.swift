import Foundation

/// One segment of a wall: a plane with its own angle. Only what the app shows is read.
struct WallDocumentSegment: Codable, Hashable, Sendable {
    /// The kind of a climbable plane; the floor is the other one.
    static let wallKind = "Wall"

    let id: UUID
    let name: String
    let kind: String
    /// The angle an admin set, in degrees.
    let angle: Int
    /// The angle a scan measured, in degrees from vertical (negative for a slab). Nil when no scan measured the
    /// segment, and absent from an older server's document.
    var measuredAngle: Double?
}

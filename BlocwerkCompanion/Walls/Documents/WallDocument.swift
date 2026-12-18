import Foundation

/// The `wall` document: what a wall view draws before any hold or boulder.
struct WallDocument: Codable, Hashable, Sendable {
    let v: Int
    let wallId: UUID
    let name: String
    let description: String?
    let angle: Int
    let generation: Int
    /// The single-image wall photo (the origin panel's fallback), or nil.
    let photoSha: String?
    /// The live panels (the newest with a photo per cell), by row then column.
    let panels: [WallDocumentPanel]
    /// Update mode; absent from an older server's document.
    var underMaintenance: Bool?
    /// The admin who turned update mode on, only while it is on: the one person who still sees the wall.
    var maintenanceByUserId: UUID?
    /// The wall's segments in its order. Optional so a document without the list still reads.
    var segments: [WallDocumentSegment]?
}

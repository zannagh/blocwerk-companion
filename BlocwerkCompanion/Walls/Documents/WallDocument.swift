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
}

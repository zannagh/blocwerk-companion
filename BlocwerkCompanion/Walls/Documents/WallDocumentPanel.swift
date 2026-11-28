import Foundation

/// One live panel of a wall: a cell of the photo grid.
struct WallDocumentPanel: Codable, Hashable, Sendable {
    let id: UUID
    let col: Int
    let row: Int
    let generation: Int
    let sha: String?
    let type: String
}

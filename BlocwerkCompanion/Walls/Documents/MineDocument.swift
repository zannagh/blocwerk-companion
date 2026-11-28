import Foundation

/// `GET /api/me/walls/{w}/mine`: the signed-in reader's own ticks, favourites and projects of one wall.
struct MineDocument: Codable, Hashable, Sendable {
    let v: Int
    let wallId: UUID
    let partition: String
    let cursor: String
    let ticks: [MineDocumentTick]
    let favourites: [UUID]
    let projects: [UUID]?
}

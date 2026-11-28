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
    /// The reader's own star rating per boulder; absent from an older server's document.
    let ratings: [MineDocumentRating]?
}

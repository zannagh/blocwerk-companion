import Foundation

/// The reader's own rating of one boulder.
struct MineDocumentRating: Codable, Hashable, Sendable {
    let boulderId: UUID
    let stars: Int
}

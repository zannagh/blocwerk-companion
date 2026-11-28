import Foundation

/// The reader's log on one boulder.
struct MineDocumentTick: Codable, Hashable, Sendable {
    let boulderId: UUID
    let attempts: Int
    let sent: Bool
    let flashed: Bool
    let lastAt: Date
}

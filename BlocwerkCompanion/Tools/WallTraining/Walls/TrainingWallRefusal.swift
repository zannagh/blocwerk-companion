import Foundation

/// A panel photo no training photo could be made from, and why.
struct TrainingWallRefusal: Codable, Hashable, Sendable {
    let panelId: UUID
    let message: String
}

import Foundation

/// A re-photographed panel of the review.
struct ReviewPanel: Codable, Equatable, Identifiable, Sendable {
    let panelId: UUID
    var col = 0
    var row = 0
    /// Its name for people ("Centre panel").
    var name: String

    var id: UUID {
        panelId
    }
}

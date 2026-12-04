import Foundation

/// The answer to one sent photo: its id, or why the instance did not take it.
struct PanelFileAnswer: Codable, Hashable, Sendable {
    var photoId: UUID?
    var problem: String?
}

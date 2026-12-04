import Foundation

/// A photo the instance has in a panel update.
struct PanelRunPhoto: Codable, Hashable, Sendable {
    let photoId: UUID
    var fileName: String?
}

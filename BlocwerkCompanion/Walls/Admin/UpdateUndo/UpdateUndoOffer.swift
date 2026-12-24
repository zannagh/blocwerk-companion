import Foundation

/// What undoing a wall's last update would do. The lists are names.
struct UpdateUndoOffer: Codable, Hashable, Sendable {
    let recordId: UUID
    /// Sent back with the undo: a wall that changed since is refused.
    let version: String
    let appliedAt: Date
    let until: Date
    let panels: Int
    let bouldersKept: [String]
    let bouldersEdited: [String]
    let holdsLeft: [String]
    let holdsBack: [String]
    let linksLost: Int
    /// `unchanged`, `earlier` or `hidden`: what happens to the 3D model.
    let model: String
}

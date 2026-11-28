import Foundation

/// One hold of a boulder: a reference into the holds document and its role.
struct BouldersDocumentHold: Codable, Hashable, Sendable {
    let holdId: UUID
    /// `Normal`, `Start` or `Top`.
    let type: String
    /// `HandAndFoot`, `HandOnly` or `FootOnly`.
    let usage: String
}

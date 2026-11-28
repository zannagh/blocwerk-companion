import Foundation

/// One go on a boulder by anyone on the wall (`GET /api/v1/walls/{w}/boulders/{b}/attempts`, members only).
struct BoulderLogEntry: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    let userId: UUID?
    let userName: String
    /// `Attempt`, `Send` or `Flash`.
    let type: String
    let timestamp: Date
    /// The reader's own (the ones they may delete).
    let mine: Bool

    var ascent: AscentType {
        AscentType(rawValue: type) ?? .attempt
    }
}

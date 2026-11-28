import Foundation

/// One of the reader's own logged goes (`GET /api/v1/me/attempts`).
struct AttemptRecord: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    let boulderId: UUID
    /// `Attempt`, `Send` or `Flash`.
    let type: String
    let timestamp: Date
    let notes: String?
    let clientRequestId: UUID?

    var ascent: AscentType {
        AscentType(rawValue: type) ?? .attempt
    }
}

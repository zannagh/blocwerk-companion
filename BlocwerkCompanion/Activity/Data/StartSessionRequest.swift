import Foundation

struct StartSessionRequest: Codable, Equatable, Sendable {
    let wallId: UUID
    /// One per start, reused on a retry: a replayed start ends nothing and returns the session already open.
    var clientRequestId: UUID?
}

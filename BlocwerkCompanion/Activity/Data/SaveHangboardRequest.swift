import Foundation

struct SaveHangboardRequest: Codable, Equatable, Sendable {
    let edgeSizeMm: Int
    let additionalWeightKg: Double
    let durationSeconds: Double
    let sets: Int
    /// One per session, reused on a retry, so a retry after a timeout cannot save the session twice.
    var clientRequestId: UUID?
}

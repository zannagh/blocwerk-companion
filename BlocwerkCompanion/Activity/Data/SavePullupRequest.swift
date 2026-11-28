import Foundation

struct SavePullupRequest: Codable, Equatable, Sendable {
    let repetitions: Int
    let additionalWeightKg: Double
    let sets: Int
    /// One per session, reused on a retry, so a retry after a timeout cannot save the session twice.
    var clientRequestId: UUID?
}

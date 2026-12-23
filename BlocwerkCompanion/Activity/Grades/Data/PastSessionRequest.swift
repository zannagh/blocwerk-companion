import Foundation

/// Adds a session that is over, in a gym or in no place.
struct PastSessionRequest: Codable, Equatable, Sendable {
    /// The instant with its zone: the instance refuses a time without one.
    let startedAt: String
    let minutes: Int
    var gymId: UUID?
    /// Reused when the same times are sent again, so a lost answer does not add the session twice.
    var clientRequestId = UUID()

    init(start: Date, minutes: Int, gymId: UUID? = nil) {
        startedAt = start.formatted(.iso8601)
        self.minutes = minutes
        self.gymId = gymId
    }
}

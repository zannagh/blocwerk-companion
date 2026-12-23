import Foundation

/// Adds a session that is over, in no place.
struct PastSessionRequest: Codable, Equatable, Sendable {
    /// The instant with its zone: the instance refuses a time without one.
    let startedAt: String
    let minutes: Int
    /// Reused when the same times are sent again, so a lost answer does not add the session twice.
    var clientRequestId = UUID()

    init(start: Date, minutes: Int) {
        startedAt = start.formatted(.iso8601)
        self.minutes = minutes
    }
}

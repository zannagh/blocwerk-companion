import Foundation

/// Adds a session that is over, in a gym or in no place.
struct PastSessionRequest: Codable, Equatable, Sendable {
    /// The instant with the phone's offset then: the instance takes the session's day from it, and refuses a time without one.
    let startedAt: String
    let minutes: Int
    var gymId: UUID?
    /// Nil without any, so the body is as an older instance takes it.
    var boulders: [PastSessionBoulder]?
    /// Reused when the same times are sent again, so a lost answer does not add the session twice.
    var clientRequestId = UUID()

    init(start: Date, minutes: Int, gymId: UUID? = nil, boulders: [PastSessionBoulder] = [], timeZone: TimeZone = .current) {
        startedAt = start.formatted(Date.ISO8601FormatStyle(timeZoneSeparator: .colon, timeZone: timeZone))
        self.minutes = minutes
        self.gymId = gymId
        self.boulders = boulders.isEmpty ? nil : boulders
    }
}

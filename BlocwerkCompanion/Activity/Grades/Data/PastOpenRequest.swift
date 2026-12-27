import Foundation

/// Opens a past session for logging: its day and length, and one place. Nil keys are not sent.
struct PastOpenRequest: Codable, Equatable, Sendable {
    let startedAt: String
    let minutes: Int
    var gymId: UUID?
    var wallId: UUID?
    /// Reused when the same times and place are sent again, so a lost answer does not open a second session.
    var clientRequestId = UUID()

    init(start: Date, minutes: Int, place: PastPlace, timeZone: TimeZone = .current) {
        startedAt = PastSessionRequest.instant(start, in: timeZone)
        self.minutes = minutes
        switch place {
        case .gym(let id): gymId = id
        case .wall(let id): wallId = id
        }
    }

    /// The place as it was asked for, to tell a retry from another try.
    var place: PastPlace? {
        gymId.map(PastPlace.gym) ?? wallId.map(PastPlace.wall)
    }
}

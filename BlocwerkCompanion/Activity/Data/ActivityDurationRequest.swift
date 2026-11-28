import Foundation

/// `PATCH /api/v1/me/activities/{id}`: sets the length (0 to 1440 minutes) and so marks it as entered by hand.
struct ActivityDurationRequest: Encodable, Equatable, Sendable {
    let durationMinutes: Int
}

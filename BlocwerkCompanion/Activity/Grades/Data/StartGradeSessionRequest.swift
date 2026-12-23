import Foundation

/// Starts a session by grade, in a gym or in no place.
struct StartGradeSessionRequest: Codable, Equatable, Sendable {
    let clientRequestId: UUID
}

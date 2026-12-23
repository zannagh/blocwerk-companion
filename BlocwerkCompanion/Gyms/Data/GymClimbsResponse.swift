import Foundation

/// The reader's climbs in a gym, newest first.
struct GymClimbsResponse: Codable, Equatable, Sendable {
    let ascents: [GymClimb]
}

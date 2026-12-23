import Foundation

/// One page of the gyms, by name.
struct GymsResponse: Codable, Equatable, Sendable {
    let gyms: [Gym]
    /// Nil on the last page.
    let nextPage: Int?
}

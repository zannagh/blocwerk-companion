import Foundation

/// A boulder of a past session and how it went.
struct PastSessionBoulder: Codable, Equatable, Sendable {
    let boulderId: UUID
    let type: AscentType
}

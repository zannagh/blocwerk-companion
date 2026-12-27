import Foundation

/// The answer of the routes that open, read or finish a past session for logging.
struct PastSessionAnswer: Codable, Sendable {
    let session: ClimbingSession
}

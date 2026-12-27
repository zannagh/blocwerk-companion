import Foundation

/// Where a past session that stays open was: in a gym or on a home wall (grades only is today's way, never left open).
enum PastPlace: Hashable, Sendable {
    case gym(UUID)
    case wall(UUID)
}

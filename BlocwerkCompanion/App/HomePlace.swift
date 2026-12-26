import Foundation

/// What Home opens: a wall or a gym, never both.
enum HomePlace: Hashable, Sendable {
    case wall(UUID)
    case gym(UUID)
}

import Foundation

/// What a tap on the photo means.
enum LookOverTap: Equatable {
    case hold(UUID)
    /// Bare wall.
    case spot
    /// A hold, for somebody who may not say that it is the missing one.
    case blocked
    case outside
}

import Foundation

/// A page pushed on the Activity tab.
enum ActivityRoute: Hashable {
    case activity(UUID)
    case hangboard
    case pullups
}

import Foundation

/// When a page follows its wall: on this instance, with the app in the foreground, once the wall is loaded.
struct FollowKey: Hashable {
    let identity: String?
    let isActive: Bool
    let isLoaded: Bool

    var shouldFollow: Bool {
        identity != nil && isActive && isLoaded
    }
}

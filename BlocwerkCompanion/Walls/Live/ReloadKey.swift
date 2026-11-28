import Foundation

/// What a page reloads on: the instance, and its revision from the live feed.
struct ReloadKey: Hashable {
    let identity: String?
    let revision: Int
}

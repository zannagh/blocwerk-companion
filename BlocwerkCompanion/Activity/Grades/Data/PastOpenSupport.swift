import Foundation

/// The instances that answered 404 to "open a past session" in this run. A 404 cannot be told from "no such gym or wall",
/// and `GET .../logging` also answers 404 for "none open", so there is nothing to probe: the first try says. Only
/// remembered until the app restarts, so an instance that was updated is found again.
@MainActor
enum PastOpenSupport {
    private static var older: Set<String> = []

    static func isOlder(_ service: any ActivityService) -> Bool {
        older.contains(service.cacheIdentity)
    }

    static func markOlder(_ service: any ActivityService) {
        older.insert(service.cacheIdentity)
    }

    /// For tests: the next try asks the instance again.
    static func forget() {
        older = []
    }
}

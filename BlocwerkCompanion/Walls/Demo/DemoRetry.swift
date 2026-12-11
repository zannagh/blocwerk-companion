import Foundation

/// When a demo that could not be loaded is asked again by itself (the Retry button stays): after a wait that grows with
/// each failure, and at once when the app comes back to the foreground or the network comes back.
enum DemoRetry {
    static let firstDelay = Duration.seconds(2)
    static let longestDelay = Duration.seconds(60)

    /// The wait before the next try after `failures` failed ones in a row: 2, 4, 8, 16, 32 s, then a minute each.
    static func delay(afterFailures failures: Int) -> Duration {
        let doublings = min(max(failures - 1, 0), 6)
        return min(firstDelay * (1 << doublings), longestDelay)
    }

    /// Whether a network change is a reason to ask again now: there is a network again after none. The first value
    /// (nothing known before) is not.
    static func networkReturned(from old: ScanNetwork?, to new: ScanNetwork) -> Bool {
        old == ScanNetwork.none && new != .none
    }
}

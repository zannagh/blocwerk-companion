import Foundation

/// Spaces out the rebuilds of the coloured mesh.
struct OverlayClock: Sendable {
    private var last: TimeInterval?

    mutating func isDue(at time: TimeInterval, interval: TimeInterval) -> Bool {
        if let last, time - last < interval, time >= last {
            return false
        }
        last = time
        return true
    }
}

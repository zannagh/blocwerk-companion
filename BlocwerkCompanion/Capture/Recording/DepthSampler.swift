import Foundation

/// Depth and confidence are stored at a lower rate than the video. This picks the frames.
struct DepthSampler: Sendable {
    /// Seconds between depth samples: 5 per second.
    var interval: TimeInterval = 0.2

    private var lastSample: TimeInterval?

    init(interval: TimeInterval = 0.2) {
        self.interval = interval
    }

    /// - Parameter intervalScale: values above 1 sample less often (thermal pressure).
    func isDue(at time: TimeInterval, intervalScale: Double = 1) -> Bool {
        guard let lastSample else {
            return true
        }
        // Half a millisecond of slack, so frame timestamp jitter does not skip a whole frame.
        return time - lastSample >= interval * intervalScale - 0.0005
    }

    mutating func markSampled(at time: TimeInterval) {
        lastSample = time
    }
}

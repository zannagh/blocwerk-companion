import Foundation

/// Depth and confidence are stored at a lower rate than the video. This picks the frames.
struct DepthSampler: Sendable {
    /// Seconds between depth samples: 10 per second.
    var interval: TimeInterval = 0.1

    private var lastWritten: TimeInterval?
    private var isPending = false

    init(interval: TimeInterval = 0.1) {
        self.interval = interval
    }

    /// False while a sample is on its way to disk.
    func isDue(at time: TimeInterval) -> Bool {
        guard !isPending else {
            return false
        }
        guard let lastWritten else {
            return true
        }
        // Half a millisecond of slack, so frame timestamp jitter does not skip a whole frame.
        return time - lastWritten >= interval - 0.0005
    }

    /// A frame with depth was queued for writing.
    mutating func markQueued() {
        isPending = true
    }

    /// The queued frame was handled. Only written depth counts as a sample.
    mutating func markHandled(at time: TimeInterval, written: Bool) {
        isPending = false
        if written {
            lastWritten = time
        }
    }
}

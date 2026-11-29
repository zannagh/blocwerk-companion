import Foundation

/// When a recording may start and when it has to end, by free space and length.
struct CaptureLimits: Sendable {
    /// About what the depth maps, poses and mesh add to the video each second.
    static let depthBytesPerSecond: Double = 750_000

    /// Enough for ten minutes at the expected rate (about 3.8 GB) plus the floor below. A longer
    /// recording goes on while there is space.
    var bytesToStart: Int64 = 4_500_000_000
    /// Recording ends below this, which leaves room to close the package.
    var bytesToKeep: Int64 = 500_000_000
    var maximumDuration: TimeInterval = 900
    /// About what today's server takes (4 GiB per package, 16 MiB of manifest): past this the
    /// recording is kept on the phone but cannot be uploaded until the server takes more.
    var serverDuration: TimeInterval = 660

    func isPastServerLimit(elapsed: TimeInterval) -> Bool {
        elapsed >= serverDuration
    }
    /// About what the 4K video (at `VideoWriter.bitRate`) and the depth maps take, until a recording has been
    /// measured: 5.6 + 0.75 MB a second.
    var expectedBytesPerSecond = Double(VideoWriter.bitRate) / 8 + Self.depthBytesPerSecond

    func canStart(freeBytes: Int64) -> Bool {
        freeBytes >= bytesToStart
    }

    /// Nil while the recording may go on.
    func stopReason(freeBytes: Int64?, elapsed: TimeInterval) -> CaptureStopReason? {
        if let freeBytes, freeBytes < bytesToKeep {
            return .lowSpace
        }
        return elapsed >= maximumDuration ? .maximumDuration : nil
    }

    /// Recording time left, limited by whichever runs out first.
    func remainingDuration(freeBytes: Int64, elapsed: TimeInterval) -> TimeInterval {
        let bySpace = Double(max(freeBytes - bytesToKeep, 0)) / expectedBytesPerSecond
        return max(min(bySpace, maximumDuration - elapsed), 0)
    }
}

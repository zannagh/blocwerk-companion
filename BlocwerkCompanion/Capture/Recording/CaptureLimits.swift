import Foundation

/// When a recording may start, when it has to end and when to mention a limit, by free space,
/// recorded time and package size. Paused time never counts.
struct CaptureLimits: Sendable {
    /// What the depth maps add to the video each second, with what the frame journal, the raw
    /// logs and the mesh take: measured 7 MB a minute of depth at 5 per second, so about 14 MB
    /// at 10 per second (0.23 MB a second). 0.4 MB leaves headroom for the rest.
    static let depthBytesPerSecond: Double = 400_000
    /// About what the server takes per package (14 GiB).
    static let serverBytes: Int64 = 14 << 30

    /// Recording ends below this, which leaves room to close the package.
    var bytesToKeep: Int64 = 500_000_000
    /// Recorded time over all segments.
    var maximumDuration: TimeInterval = 1800
    /// How close to running out of space or time the note appears.
    var noteLead: TimeInterval = 180
    /// Past this size the note says the package nears what the server takes: 13 GiB.
    var noteBytes: Int64 = CaptureLimits.serverBytes - (1 << 30)
    /// About what the 4K video (at `VideoWriter.bitRate`) and the depth maps take, until a recording has been
    /// measured: 3.75 + 0.4 MB a second, about 250 MB a minute.
    var expectedBytesPerSecond = Double(VideoWriter.bitRate) / 8 + Self.depthBytesPerSecond

    /// Room for a full-length recording at the expected rate, plus the floor: about 8 GB.
    var bytesToStart: Int64 {
        Int64(maximumDuration * expectedBytesPerSecond) + bytesToKeep
    }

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
    func remainingDuration(freeBytes: Int64, elapsed: TimeInterval, bytesPerSecond: Double? = nil) -> TimeInterval {
        max(min(spaceDuration(freeBytes: freeBytes, bytesPerSecond: bytesPerSecond), maximumDuration - elapsed), 0)
    }

    /// The rate of this recording once ten seconds are recorded; the expected rate before.
    func bytesPerSecond(of stats: RecordingStats) -> Double {
        guard stats.duration >= 10, stats.byteCount > 0 else {
            return expectedBytesPerSecond
        }
        return Double(stats.byteCount) / stats.duration
    }

    /// Nil while no limit is near: the note only appears within `noteLead` of running out of space
    /// or time, or once the package passes `noteBytes`.
    func note(freeBytes: Int64?, stats: RecordingStats) -> CaptureLimitNote? {
        let byTime = maximumDuration - stats.duration
        let bySpace = freeBytes.map { spaceDuration(freeBytes: $0, bytesPerSecond: bytesPerSecond(of: stats)) }
        if let bySpace, bySpace < noteLead, bySpace <= byTime {
            return .space(minutes: Self.minutes(bySpace))
        }
        if byTime < noteLead {
            return .time(minutes: Self.minutes(byTime))
        }
        return stats.byteCount >= noteBytes ? .packageSize : nil
    }

    private func spaceDuration(freeBytes: Int64, bytesPerSecond: Double?) -> TimeInterval {
        Double(max(freeBytes - bytesToKeep, 0)) / (bytesPerSecond ?? expectedBytesPerSecond)
    }

    /// Whole minutes, rounded up, at least one.
    private static func minutes(_ seconds: TimeInterval) -> Int {
        max(Int((seconds / 60).rounded(.up)), 1)
    }
}

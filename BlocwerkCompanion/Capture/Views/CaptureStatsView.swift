import SwiftUI

/// One quiet line while recording: frames, depth maps, dropped frames and the length left.
struct CaptureStatsView: View {
    let stats: RecordingStats
    var storage: StorageStatus?
    var isPaused = false

    /// Whichever runs out first, space or the 30 minutes; without a space reading (the mock scan)
    /// the time alone.
    private var remaining: String {
        let limits = CaptureLimits()
        let seconds = storage.map {
            limits.remainingDuration(
                freeBytes: $0.freeBytes, elapsed: stats.duration, bytesPerSecond: limits.bytesPerSecond(of: stats))
        } ?? max(limits.maximumDuration - stats.duration, 0)
        return "\(Int((seconds / 60).rounded(.down))) min left"
    }

    var body: some View {
        HStack(spacing: BWSpace.s) {
            if isPaused {
                Image(systemName: "pause.circle")
            }
            Text(
                ["\(stats.frameCount) frames", "\(stats.depthFrameCount) depth maps", "\(stats.droppedFrameCount) dropped", remaining]
                    .joined(separator: " · "))
                .monospacedDigit()
        }
        .bwFont(.caption)
        .foregroundStyle(.bwTextSecondary)
    }
}

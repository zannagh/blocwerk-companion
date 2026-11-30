import SwiftUI

/// One quiet line while recording: frames, depth maps, dropped frames and the length left.
struct CaptureStatsView: View {
    let stats: RecordingStats
    var storage: StorageStatus?
    var isPaused = false

    private var remaining: String? {
        guard let storage else {
            return nil
        }
        let limits = CaptureLimits()
        let seconds = limits.remainingDuration(
            freeBytes: storage.freeBytes, elapsed: stats.duration, bytesPerSecond: limits.bytesPerSecond(of: stats))
        return "\(Int((seconds / 60).rounded(.down))) min left"
    }

    var body: some View {
        HStack(spacing: BWSpace.s) {
            if isPaused {
                Image(systemName: "pause.circle")
            }
            Text(
                ["\(stats.frameCount) frames", "\(stats.depthFrameCount) depth maps", "\(stats.droppedFrameCount) dropped", remaining]
                    .compactMap { $0 }.joined(separator: " · "))
                .monospacedDigit()
        }
        .bwFont(.caption)
        .foregroundStyle(.bwTextSecondary)
    }
}

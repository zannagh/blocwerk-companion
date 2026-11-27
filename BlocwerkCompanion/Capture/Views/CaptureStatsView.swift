import SwiftUI

struct CaptureStatsView: View {
    let stats: RecordingStats
    var isPaused = false

    private var duration: String {
        Duration.seconds(stats.duration).formatted(.time(pattern: .minuteSecond))
    }

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 16) {
                Label(duration, systemImage: isPaused ? "pause.circle" : "video")
                Label(
                    stats.byteCount.formatted(.byteCount(style: .file)),
                    systemImage: "internaldrive")
                if stats.segmentCount > 1 {
                    Label("\(stats.segmentCount)", systemImage: "square.split.1x2")
                }
            }
            .font(.headline.monospacedDigit())
            Text("\(stats.frameCount) frames, \(stats.depthFrameCount) depth maps, \(stats.droppedFrameCount) dropped")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }
}

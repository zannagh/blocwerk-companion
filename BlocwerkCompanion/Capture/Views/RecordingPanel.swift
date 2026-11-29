import SwiftUI

/// While recording or paused: the wall strip, the numbers and the controls.
struct RecordingPanel: View {
    let driver: any CaptureDriving

    @State private var confirmsEarlyFinish = false

    var body: some View {
        VStack(spacing: BWSpace.xl) {
            CoverageStrip(image: driver.coverage.strip)
                .frame(height: 90)
            ReferenceLine(coverage: driver.coverage)
            CaptureStatsView(stats: driver.stats, isPaused: driver.step == .paused)
            if let storage = driver.storage {
                StorageStatusView(status: storage, isIdle: false)
            }
            if CaptureLimits().isPastServerLimit(elapsed: driver.stats.duration) {
                Text("Past 11 minutes: today's server takes less than this capture. It is kept on the iPhone; finish soon.")
                    .bwFont(.caption)
                    .foregroundStyle(.bwWarningText)
                    .multilineTextAlignment(.center)
            }
            controls
        }
        .confirmationDialog(
            "Finish with less than 90 % of what was seen covered?", isPresented: $confirmsEarlyFinish,
            titleVisibility: .visible
        ) {
            Button("Finish anyway") { driver.perform(.finish) }
            Button("Keep recording", role: .cancel) {}
        } message: {
            Text("Red and orange parts of the wall will be missing or rough in the model.")
        }
    }

    private var controls: some View {
        HStack(spacing: BWSpace.xl) {
            if driver.step == .recording {
                Button("Pause", systemImage: "pause.fill") { driver.perform(.pause) }
                    .buttonStyle(.bwSecondary)
            } else {
                Button("Resume", systemImage: "record.circle") { driver.perform(.resume) }
                    .buttonStyle(.bwPrimary)
                    .disabled(!driver.canRecord)
            }
            FinishButton(canFinish: driver.coverage.summary.canFinish) {
                if driver.coverage.summary.canFinish {
                    driver.perform(.finish)
                } else {
                    confirmsEarlyFinish = true
                }
            }
        }
    }
}

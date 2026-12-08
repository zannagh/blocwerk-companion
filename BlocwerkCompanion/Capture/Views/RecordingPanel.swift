import SwiftUI

/// While recording or paused: the wall strip, the numbers and the controls.
struct RecordingPanel: View {
    let driver: any CaptureDriving

    @State private var confirmsEarlyFinish = false

    var body: some View {
        VStack(spacing: BWSpace.l) {
            // Small, so it hides little of the camera view.
            CoverageStrip(image: driver.coverage.strip)
                .frame(maxWidth: 150, maxHeight: 44)
            CaptureStatsView(stats: driver.stats, storage: driver.storage, isPaused: driver.step == .paused)
            if let storage = driver.storage {
                StorageStatusView(status: storage, isIdle: false)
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
            FinishButton(isProminent: driver.coverage.summary.canFinish || driver.coverage.stage.isComplete) {
                if driver.coverage.summary.canFinish {
                    driver.perform(.finish)
                } else {
                    confirmsEarlyFinish = true
                }
            }
        }
    }
}

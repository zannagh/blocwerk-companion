import SwiftUI

/// While recording or paused: the wall strip, the numbers and the controls.
struct RecordingPanel: View {
    let driver: any CaptureDriving

    @State private var confirmsEarlyFinish = false

    var body: some View {
        VStack(spacing: 12) {
            CoverageStrip(coverage: driver.coverage)
                .frame(height: 90)
            if driver.step == .paused, driver.wallBox.box == nil {
                WallBoxPanel(driver: driver)
            }
            CaptureStatsView(stats: driver.stats, isPaused: driver.step == .paused)
            if let storage = driver.storage {
                StorageStatusView(status: storage, isIdle: false)
            }
            controls
        }
        .confirmationDialog(
            "Finish with less than 90 % covered?", isPresented: $confirmsEarlyFinish,
            titleVisibility: .visible
        ) {
            Button("Finish anyway") { driver.perform(.finish) }
            Button("Keep recording", role: .cancel) {}
        } message: {
            Text("Red and orange parts of the wall will be missing or rough in the model.")
        }
    }

    private var controls: some View {
        HStack(spacing: 12) {
            if driver.step == .recording {
                Button("Pause", systemImage: "pause.fill") { driver.perform(.pause) }
                    .buttonStyle(.bordered)
            } else {
                Button("Resume", systemImage: "record.circle") { driver.perform(.resume) }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .disabled(!driver.canRecord)
            }
            Button("Finish", systemImage: "checkmark") {
                if driver.coverage.summary.canFinish {
                    driver.perform(.finish)
                } else {
                    confirmsEarlyFinish = true
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(driver.coverage.summary.canFinish ? .green : .gray)
        }
        .controlSize(.large)
    }
}

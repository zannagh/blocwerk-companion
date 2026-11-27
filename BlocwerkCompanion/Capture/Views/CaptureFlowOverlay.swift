import SwiftUI

/// Everything drawn over the camera (or the mock scene): coverage and hints on top, the panel
/// of the current step at the bottom.
struct CaptureFlowOverlay: View {
    let driver: any CaptureDriving

    var body: some View {
        VStack(spacing: 8) {
            if driver.step == .recording || driver.step == .paused {
                CoverageBadge(summary: driver.coverage.summary, isMock: driver.isMock)
            } else if driver.isMock {
                MockBadge()
            }
            NoticeList(notices: driver.notices, hints: driver.hints)
            Spacer(minLength: 0)
            bottomPanel
                .padding(16)
                .frame(maxWidth: 480)
                .background(.regularMaterial, in: .rect(cornerRadius: 24))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private var bottomPanel: some View {
        switch driver.step {
        case .markWall:
            WallBoxPanel(driver: driver)
        case .recording, .paused:
            RecordingPanel(driver: driver)
        case .finishing:
            ProgressView("Saving the capture…")
                .frame(maxWidth: .infinity)
        case .finished:
            if let result = driver.result {
                CaptureSummaryView(result: result, driver: driver)
            }
        }
    }
}

import SwiftUI

/// Everything drawn over the camera (or the mock scene): coverage and hints on top, the panel
/// of the current step at the bottom.
struct CaptureFlowOverlay: View {
    let driver: any CaptureDriving

    var body: some View {
        ZStack {
            MotionRing(isShowing: driver.isMovingTooFast)
            panels
        }
    }

    private var panels: some View {
        VStack(spacing: BWSpace.m) {
            if driver.step == .recording || driver.step == .paused {
                StageBar(coverage: driver.coverage, isMock: driver.isMock) { driver.perform(.skipStage) }
            } else if let scene = driver.mockSceneTitle {
                MockBadge(scene: scene)
            }
            NoticeList(
                notices: driver.notices,
                note: driver.note,
                dismissNote: { driver.perform(.dismissNote) },
                hint: driver.hints.first)
            Spacer(minLength: 0)
            bottomPanel
                .padding(BWSpace.xxl)
                .frame(maxWidth: 480)
                .bwHUDPanel()
        }
        .padding(.horizontal, BWSpace.xxl)
        .padding(.vertical, BWSpace.m)
    }

    @ViewBuilder
    private var bottomPanel: some View {
        switch driver.step {
        case .ready:
            ReadyPanel(driver: driver)
        case .recording, .paused:
            RecordingPanel(driver: driver)
        case .finishing:
            ProgressView("Saving the capture…")
                .bwFont(.secondary)
                .frame(maxWidth: .infinity)
        case .finished:
            if let result = driver.result {
                CaptureSummaryView(result: result, driver: driver)
            }
        }
    }
}

import AVFoundation
import SwiftUI

struct CaptureView: View {
    let isSelected: Bool

    @Environment(CaptureController.self) private var controller
    @Environment(\.scenePhase) private var scenePhase
    @State private var cameraAccess: Bool?

    private var shouldRun: Bool {
        // `.inactive` (a notification, Control Center) must not pause a recording.
        isSelected && scenePhase != .background && cameraAccess == true
    }

    var body: some View {
        Group {
            if cameraAccess == false {
                CameraDeniedView()
            } else {
                ZStack {
                    CaptureARView(
                        session: controller.session,
                        coverage: controller.coverage,
                        overlay: controller.overlay,
                        overlayVersion: controller.overlayVersion,
                        target: controller.target,
                        showsOverlay: controller.thermal == .normal,
                        onTap: controller.handleTap)
                        .ignoresSafeArea()
                    CaptureFlowOverlay(driver: controller)
                }
            }
        }
        .task(id: scenePhase) {
            cameraAccess = await AVCaptureDevice.requestAccess(for: .video)
        }
        .onChange(of: shouldRun, initial: true) { _, run in
            if run {
                controller.startSession()
            } else {
                Task { await controller.pauseSession() }
            }
        }
    }
}

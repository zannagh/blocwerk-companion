import AVFoundation
import SwiftUI

/// The full screen capture of one hold, in the way its scan says.
struct HoldCaptureCover: View {
    let item: HoldScanItem
    let onClose: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @State private var cameraAccess: Bool?

    var body: some View {
        Group {
            switch cameraAccess {
            case nil:
                Color.bwBg.ignoresSafeArea()
            case false?:
                CameraDeniedView(message: "Allow camera access in Settings to scan a hold.")
                    .overlay(alignment: .bottom) {
                        Button("Close", action: onClose)
                            .buttonStyle(.bwSecondary)
                            .padding(BWSpace.xxl)
                    }
            case true?:
                if item.record.way.usesAppleCapture {
                    AppleHoldCaptureView(item: item, onClose: onClose)
                } else {
                    HoldGuideView(item: item, onClose: onClose)
                }
            }
        }
        .task(id: scenePhase == .active) {
            cameraAccess = await AVCaptureDevice.requestAccess(for: .video)
        }
    }
}

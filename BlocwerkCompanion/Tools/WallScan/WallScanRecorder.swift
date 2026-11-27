import SwiftUI

/// THE SEAM for the capture feature. This is the only place outside `Capture/` that shows the
/// recording screen: replace the body's `CaptureScreen` with the capture feature's single view
/// when its branches merge. Everything else here is the close button around it.
struct WallScanRecorder: View {
    let close: () -> Void

    @Environment(CaptureController.self) private var controller

    var body: some View {
        CaptureScreen(isSelected: true)
            .overlay(alignment: .topLeading) {
                Button("Close", systemImage: "xmark", action: close)
                    .buttonStyle(.bwIcon)
                    .labelStyle(.iconOnly)
                    .padding(BWSpace.m)
                    .background(.bwBgSurface, in: .circle)
                    .overlay { Circle().strokeBorder(.bwBorder) }
                    .padding(BWSpace.xl)
            }
            .onDisappear {
                Task { await controller.pauseSession() }
            }
    }
}

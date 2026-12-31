import SwiftUI

/// THE SEAM for the capture feature. This is the only place outside `Capture/` that shows the
/// recording screen: replace the body's `CaptureScreen` with the capture feature's single view
/// when its branches merge. Everything else here is the close button around it.
struct WallScanRecorder: View {
    let close: () -> Void

    @Environment(CaptureController.self) private var controller

    var body: some View {
        // Only the recording ends its session: that also switches auto-lock on again, which a computation must not have.
        if HoldScanLibrary.shared.isComputing {
            HoldComputingNotice(library: .shared, close: close)
        } else {
            recorder
        }
    }

    private var recorder: some View {
        WallCaptureView()
            // A bar of its own above the capture screen's badge and notices.
            .safeAreaInset(edge: .top) {
                HStack {
                    Button("Close", systemImage: "xmark", action: close)
                        .buttonStyle(.bwIcon)
                        .labelStyle(.iconOnly)
                        .padding(BWSpace.m)
                        .background(.bwBgSurface, in: .circle)
                        .overlay { Circle().strokeBorder(.bwBorder) }
                    Spacer()
                }
                .padding(.horizontal, BWSpace.xl)
            }
            .onDisappear {
                Task { await controller.pauseSession() }
            }
    }
}

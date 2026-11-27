import SwiftUI

/// The capture screen over a synthetic wall: for the simulator, demos and screenshots.
struct MockScanScreen: View {
    /// Nil when the mock is the capture tab itself (simulator).
    var onClose: (() -> Void)?

    @State private var controller = MockScanController(options: .from())

    var body: some View {
        ZStack(alignment: .topLeading) {
            MockSceneView(controller: controller)
                .ignoresSafeArea()
            CaptureFlowOverlay(driver: controller)
            if let onClose {
                Button("Close", systemImage: "xmark.circle.fill") {
                    controller.stop()
                    onClose()
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.bwIcon)
                .bwHUDPanel()
                .padding(BWSpace.xxl)
            }
        }
        .task { await controller.start() }
        .onDisappear { controller.stop() }
    }
}

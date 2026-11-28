import SwiftUI

/// The capture screen over a mock scene (the synthetic wall or a loaded wall model): for the
/// simulator, demos and screenshots.
struct MockScanScreen: View {
    /// Nil when the mock is the capture screen itself (simulator).
    var onClose: (() -> Void)?

    @State private var controller: MockScanController?

    var body: some View {
        ZStack {
            if let controller {
                MockSceneView(controller: controller)
                    .ignoresSafeArea()
                CaptureFlowOverlay(driver: controller)
                    .task { await controller.start() }
            } else {
                ProgressView("Loading the scene…")
                    .bwFont(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        // A bar of its own, so the button does not cover the badge and the notices.
        .safeAreaInset(edge: .top) {
            if let onClose {
                HStack {
                    Button("Close", systemImage: "xmark.circle.fill") {
                        controller?.stop()
                        onClose()
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.bwIcon)
                    .bwHUDPanel()
                    Spacer()
                }
                .padding(.horizontal, BWSpace.xxl)
            }
        }
        .task {
            guard controller == nil else {
                return
            }
            let (scene, problem) = await MockSceneChoice.load()
            let loaded = MockScanController(scene: scene, options: .from())
            loaded.errorMessage = problem
            controller = loaded
        }
        .onDisappear { controller?.stop() }
    }
}

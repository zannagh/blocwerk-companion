import ARKit
import RealityKit
import SwiftUI

/// The camera feed with the mesh coloured by coverage drawn over it. A tap on a surface makes
/// it the reference direction.
struct CaptureARView: UIViewRepresentable {
    let session: ARSession
    let coverage: CoverageDisplay
    let overlay: [OverlayChunk]
    let overlayVersion: Int
    let target: HintTarget?
    /// The overlay costs GPU time, so it goes when the iPhone is hot.
    let showsOverlay: Bool
    let onTap: (WallTap) -> Void

    func makeCoordinator() -> CaptureARCoordinator {
        CaptureARCoordinator()
    }

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero, cameraMode: .ar, automaticallyConfigureSession: false)
        view.session = session
        view.scene.addAnchor(context.coordinator.overlay.root)
        let tap = UITapGestureRecognizer(
            target: context.coordinator, action: #selector(CaptureARCoordinator.tapped(_:)))
        view.addGestureRecognizer(tap)
        return view
    }

    func updateUIView(_ view: ARView, context: Context) {
        context.coordinator.onTap = onTap
        context.coordinator.overlay.update(
            reference: coverage.reference, overlay: overlay, version: overlayVersion,
            showsCoverage: showsOverlay)
        context.coordinator.overlay.show(target)
    }
}

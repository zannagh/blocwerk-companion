import ARKit
import RealityKit
import SwiftUI

/// The camera feed with the wall box and the coverage patches drawn over it. Before the wall
/// box exists, ARKit's mesh is shown so the climber sees what the phone has found.
struct CaptureARView: UIViewRepresentable {
    let session: ARSession
    let box: WallBox?
    let coverage: CoverageDisplay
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
        context.coordinator.overlay.update(box: box, coverage: coverage, showsCoverage: showsOverlay)
        if showsOverlay, box == nil {
            view.debugOptions.insert(.showSceneUnderstanding)
        } else {
            view.debugOptions.remove(.showSceneUnderstanding)
        }
    }
}

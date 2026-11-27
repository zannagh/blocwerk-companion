import RealityKit
import SwiftUI

/// The synthetic wall rendered by RealityKit without AR, seen through the virtual camera, with
/// the same wall box and coverage overlay as the real capture.
struct MockSceneView: UIViewRepresentable {
    let controller: MockScanController

    func makeCoordinator() -> MockSceneCoordinator {
        MockSceneCoordinator(controller: controller)
    }

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero, cameraMode: .nonAR, automaticallyConfigureSession: false)
        view.environment.background = .color(UIColor(red: 0.29, green: 0.31, blue: 0.34, alpha: 1))
        let anchor = AnchorEntity(world: .zero)
        anchor.addChild(SyntheticWallEntity.make(controller.wall))
        anchor.addChild(SyntheticWallEntity.light())
        anchor.addChild(context.coordinator.camera)
        view.scene.addAnchor(anchor)
        view.scene.addAnchor(context.coordinator.overlay.root)
        let tap = UITapGestureRecognizer(
            target: context.coordinator, action: #selector(MockSceneCoordinator.tapped(_:)))
        view.addGestureRecognizer(tap)
        return view
    }

    func updateUIView(_ view: ARView, context: Context) {
        context.coordinator.camera.transform = Transform(matrix: controller.cameraTransform)
        context.coordinator.overlay.update(
            box: controller.wallBox.box, coverage: controller.coverage, showsCoverage: true)
    }
}

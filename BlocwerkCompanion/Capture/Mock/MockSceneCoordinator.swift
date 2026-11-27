import RealityKit
import UIKit

@MainActor
final class MockSceneCoordinator: NSObject {
    let overlay = CaptureSceneOverlay()
    let camera = PerspectiveCamera()
    private let controller: MockScanController

    init(controller: MockScanController) {
        self.controller = controller
        // The same horizontal field of view as the synthetic video, so the whole wall fits.
        camera.camera.fieldOfViewInDegrees = 66
        camera.camera.fieldOfViewOrientation = .horizontal
        super.init()
    }

    /// Taps on the scene pick the reference surface, like taps on the camera view.
    @objc func tapped(_ recognizer: UITapGestureRecognizer) {
        guard let view = recognizer.view as? ARView,
              let ray = view.ray(through: recognizer.location(in: view))
        else {
            return
        }
        let wallRay = Ray(origin: ray.origin, direction: simd_normalize(ray.direction))
        controller.handleTap(WallTap(hit: controller.scene.raycast(wallRay), ray: wallRay, camera: ray.origin))
    }
}

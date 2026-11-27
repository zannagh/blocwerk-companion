import RealityKit
import UIKit

@MainActor
final class CaptureARCoordinator: NSObject {
    let overlay = CaptureSceneOverlay()
    var onTap: (WallTap) -> Void = { _ in }

    @objc func tapped(_ recognizer: UITapGestureRecognizer) {
        guard let view = recognizer.view as? ARView else {
            return
        }
        let point = recognizer.location(in: view)
        guard let ray = view.ray(through: point) else {
            return
        }
        let hit = view.raycast(from: point, allowing: .estimatedPlane, alignment: .any).first
        let camera = view.cameraTransform.translation
        onTap(WallTap(
            hit: hit.map { SIMD3<Float>($0.worldTransform.columns.3.x, $0.worldTransform.columns.3.y, $0.worldTransform.columns.3.z) },
            ray: Ray(origin: ray.origin, direction: simd_normalize(ray.direction)),
            camera: camera))
    }
}

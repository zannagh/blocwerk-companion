import ARKit
import RealityKit
import SwiftUI

/// The camera picture with the box. A tap gives the place on the surface under the finger.
struct HoldGuideCameraView: UIViewRepresentable {
    let session: ARSession
    let box: HoldBox?
    /// Nil when there is no surface under the finger.
    let onTap: (SIMD3<Float>?) -> Void

    @MainActor
    final class Coordinator: NSObject {
        let boxEntity = HoldBoxEntity()
        var onTap: (SIMD3<Float>?) -> Void = { _ in }

        @objc func tapped(_ tap: UITapGestureRecognizer) {
            guard let view = tap.view as? ARView else {
                return
            }
            let hits = view.raycast(from: tap.location(in: view), allowing: .estimatedPlane, alignment: .any)
            onTap(hits.first.map { hit in
                let place = hit.worldTransform.columns.3
                return SIMD3(place.x, place.y, place.z)
            })
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero, cameraMode: .ar, automaticallyConfigureSession: false)
        view.session = session
        view.scene.addAnchor(context.coordinator.boxEntity.root)
        view.addGestureRecognizer(
            UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapped(_:))))
        return view
    }

    func updateUIView(_ view: ARView, context: Context) {
        context.coordinator.onTap = onTap
        context.coordinator.boxEntity.show(box)
    }
}

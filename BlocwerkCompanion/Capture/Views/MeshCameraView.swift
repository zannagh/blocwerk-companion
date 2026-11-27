import ARKit
import RealityKit
import SwiftUI

/// The camera feed with the reconstructed LiDAR mesh drawn over it, showing what is covered.
struct MeshCameraView: UIViewRepresentable {
    let session: ARSession
    /// The overlay costs GPU time, so it goes when the iPhone is hot.
    let showsMesh: Bool

    func makeUIView(context: Context) -> UIView {
        #if targetEnvironment(simulator)
        return UIView()
        #else
        let view = ARView(frame: .zero, cameraMode: .ar, automaticallyConfigureSession: false)
        view.session = session
        return view
        #endif
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        #if !targetEnvironment(simulator)
        guard let view = uiView as? ARView else {
            return
        }
        if showsMesh {
            view.debugOptions.insert(.showSceneUnderstanding)
        } else {
            view.debugOptions.remove(.showSceneUnderstanding)
        }
        #endif
    }
}

import SceneKit
import SwiftUI

/// An `SCNView` on a clear background showing the lens scene through its own camera, without user camera control.
struct ScanLensSceneView: UIViewRepresentable {
    let scene: ScanLensScene

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.backgroundColor = .clear
        view.isOpaque = false
        view.antialiasingMode = .multisampling4X
        view.scene = scene.scene
        view.pointOfView = scene.cameraNode
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        view.pointOfView = scene.cameraNode
    }
}

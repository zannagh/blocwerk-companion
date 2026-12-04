import SwiftUI
import UIKit

/// The system camera for one photo. It shows its own "Retake" and "Use Photo".
struct PanelCamera: UIViewControllerRepresentable {
    let done: (UIImage?) -> Void

    static var isAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    func makeCoordinator() -> PanelCameraCoordinator {
        PanelCameraCoordinator(done: done)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let camera = UIImagePickerController()
        camera.sourceType = .camera
        camera.delegate = context.coordinator
        return camera
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}
}

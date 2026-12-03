import UIKit

/// Hands the taken photo over as JPEG data, or nil when the reader cancelled.
final class PanelCameraCoordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    private let done: (Data?) -> Void

    init(done: @escaping (Data?) -> Void) {
        self.done = done
    }

    func imagePickerController(
        _ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) {
        done((info[.originalImage] as? UIImage)?.jpegData(compressionQuality: 0.95))
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        done(nil)
    }
}

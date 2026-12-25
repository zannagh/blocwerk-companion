import SwiftUI

/// The missing hold's photo in SwiftUI. UIKit like the hold editor's stage: outlines that are only transformed follow a
/// finger.
struct LookOverStage: UIViewRepresentable {
    let photo: UIImage
    let state: LookOverStageState
    /// A tap, in shares of the photo.
    let tapped: (CGPoint) -> Void
    /// The photo was moved or zoomed.
    let moved: () -> Void

    func makeUIView(context: Context) -> LookOverStageView {
        LookOverStageView()
    }

    func updateUIView(_ view: LookOverStageView, context: Context) {
        view.tapped = tapped
        view.moved = moved
        view.show(photo, state)
    }
}

import SwiftUI
import UIKit

/// The stage in SwiftUI. It is UIKit: moving hundreds of outlines with a finger needs layers that are only transformed.
struct HoldStage: UIViewRepresentable {
    let session: HoldEditorSession
    let photo: UIImage
    let state: HoldStageState

    func makeUIView(context: Context) -> HoldStageView {
        HoldStageView(session: session)
    }

    func updateUIView(_ view: HoldStageView, context: Context) {
        view.isUserInteractionEnabled = context.environment.isEnabled
        view.show(photo, state)
    }
}

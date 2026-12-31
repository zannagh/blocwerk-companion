import SwiftUI

/// The end of a capture: how many pictures there are, and why it ended when nobody asked for it.
struct HoldCaptureEnd: View {
    let pictures: Int
    let reason: String?
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: BWSpace.xl) {
            if let reason {
                BWNotice(text: reason, kind: .warning)
            }
            Text(pictures >= HoldReconstruction.fewestPictures
                ? "\(pictures) pictures saved. You can compute the model now or after the other holds."
                : "\(pictures) pictures are too few for a model. Scan the hold again.")
                .bwFont(.secondary)
            Button("Done", action: onClose)
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        }
    }
}

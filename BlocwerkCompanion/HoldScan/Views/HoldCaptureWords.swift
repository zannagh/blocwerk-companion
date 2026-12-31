import SwiftUI

/// What to do next, over the camera picture, with the button that leaves the capture.
struct HoldCaptureWords: View {
    let text: String
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: BWSpace.m) {
            Text(text)
                .bwFont(.body)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .accessibilityAddTraits(.updatesFrequently)
            Button("Close", systemImage: "xmark", action: onClose)
                .buttonStyle(.bwIcon)
        }
        .padding(BWSpace.l)
        .bwHUDPanel()
        .padding(BWSpace.xl)
    }
}

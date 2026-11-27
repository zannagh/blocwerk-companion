import SwiftUI

/// One short piece of advice over the camera, in the theme's warning colours.
struct HintChip: View {
    let hint: CaptureHint

    var body: some View {
        Label(hint.text, systemImage: hint.systemImage)
            .bwFont(.compactButton)
            .padding(.vertical, BWSpace.s)
            .padding(.horizontal, BWSpace.xl)
            .foregroundStyle(.bwWarningText)
            .background(Color.bwWarningBg, in: .capsule)
            .overlay { Capsule().strokeBorder(Color.bwWarningText.opacity(0.35)) }
            .bwShadow(.lg)
    }
}

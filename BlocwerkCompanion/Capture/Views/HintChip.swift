import SwiftUI

/// The one piece of advice over the camera: what to film next and where, with an arrow towards
/// it when it is off to a side.
struct HintChip: View {
    let hint: CaptureHint

    var body: some View {
        Label {
            Text(hint.text)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: hint.systemImage)
                .fontWeight(.bold)
        }
        .bwFont(.compactButton)
        .padding(.vertical, BWSpace.m)
        .padding(.horizontal, BWSpace.xl)
        .foregroundStyle(.bwInfoText)
        .background(Color.bwInfoBg, in: .rect(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.bwInfoText.opacity(0.35)) }
        .bwShadow(.lg)
        .accessibilityElement(children: .combine)
    }
}

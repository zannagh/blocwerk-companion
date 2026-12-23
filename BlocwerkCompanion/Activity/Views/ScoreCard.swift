import SwiftUI

struct ScoreCard: View {
    let label: String
    let text: String
    let note: String?

    init(label: String, value: Double, note: String?) {
        self.init(label: label, text: String(Int(value.rounded())), note: note)
    }

    /// For a figure that is not a whole score.
    init(label: String, text: String, note: String?) {
        self.label = label
        self.text = text
        self.note = note
    }

    var body: some View {
        VStack(spacing: BWSpace.xs) {
            Text(label).bwFont(.overline).foregroundStyle(.bwTextSecondary)
            Text(text)
                .bwFont(.stat)
                .monospacedDigit()
                .foregroundStyle(.bwTextHeading)
            Text(note ?? " ").bwFont(.small).fontWeight(.semibold).foregroundStyle(.bwAccent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, BWSpace.xxl)
        .padding(.horizontal, BWSpace.m)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .bwShadow(.md)
        .accessibilityElement(children: .combine)
    }
}

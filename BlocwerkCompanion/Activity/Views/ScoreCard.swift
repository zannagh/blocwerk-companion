import SwiftUI

struct ScoreCard: View {
    let label: String
    let value: Double
    let note: String?

    var body: some View {
        VStack(spacing: BWSpace.xs) {
            Text(label).bwFont(.overline).foregroundStyle(.bwTextSecondary)
            Text(String(Int(value.rounded())))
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

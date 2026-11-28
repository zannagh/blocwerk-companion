import SwiftUI

/// A centred number over an overline label, on a surface tile.
struct BWStatTile: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: BWSpace.xs) {
            Text(value)
                .bwFont(.stat)
                .monospacedDigit()
                .foregroundStyle(.bwTextHeading)
            Text(label)
                .bwFont(.overline)
                .foregroundStyle(.bwTextSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 14)
        .padding(.horizontal, BWSpace.l)
        .padding(.bottom, BWSpace.xl)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.lg))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.lg).strokeBorder(.bwBorderLight) }
        .bwShadow(.sm)
        .accessibilityElement(children: .combine)
    }
}

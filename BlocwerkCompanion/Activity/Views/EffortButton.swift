import SwiftUI

/// One value of the effort scale, filled when it is the rating.
struct EffortButton: View {
    let rating: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: BWRadius.small)
        Button(action: action) {
            Text("\(rating)")
                .bwFont(.button)
                .monospacedDigit()
                .foregroundStyle(isSelected ? .bwOnAccent : .bwText)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(isSelected ? Color.bwAccentFill : .bwBgSurfaceAlt, in: shape)
                .overlay { shape.strokeBorder(isSelected ? Color.bwAccentFill : .bwBorder) }
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(EffortScale.spoken(rating))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

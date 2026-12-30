import SwiftUI

/// "Filter", over the map and beside the number of sections; dark while something is filtered.
struct GymFilterButton: View {
    let isSet: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("Filter", systemImage: "line.3.horizontal.decrease")
                .bwFont(.compactButton)
                .foregroundStyle(isSet ? Color.bwBgSurface : .bwTextHeading)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(isSet ? Color.bwTextHeading : .bwBgSurface, in: .rect(cornerRadius: BWRadius.lg))
                .overlay { RoundedRectangle(cornerRadius: BWRadius.lg).strokeBorder(.bwBorder) }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSet ? .isSelected : [])
    }
}

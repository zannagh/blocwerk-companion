import SwiftUI

/// The web's focus toggle on a boulder's photo: dims the photo so the boulder's holds stand out. Remembered on this
/// device, as the web keeps it in the browser.
struct BoulderFocusButton: View {
    @Binding var isOn: Bool

    /// The `UserDefaults` key, shared by every boulder photo (the web's `blocwerk-boulder-focus`).
    static let key = "bwBoulderFocus"

    var body: some View {
        Button("Focus on the boulder", systemImage: isOn ? "lightbulb.fill" : "lightbulb") {
            withAnimation(.linear(duration: 0.12)) { isOn.toggle() }
        }
        .labelStyle(.iconOnly)
        .font(.system(size: 17, weight: .medium))
        .foregroundStyle(isOn ? Color.bwOnAccent : .bwTextHeading)
        .frame(width: 38, height: 38)
        .background(isOn ? Color.bwAccentFill : .bwBgSurface, in: .circle)
        .overlay { Circle().strokeBorder(.bwBorder) }
        .bwShadow(.md)
        .accessibilityHint("Dims the photo so the boulder's holds stand out")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

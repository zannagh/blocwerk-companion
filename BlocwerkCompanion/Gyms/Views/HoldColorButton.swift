import SwiftUI

/// A hold colour to pick, 44 points to the tap.
struct HoldColorButton: View {
    let color: String
    let isPicked: Bool
    let pick: () -> Void

    var body: some View {
        Button(action: pick) {
            HoldColorDot(color: color, size: 26)
                .padding(BWSpace.xs)
                .overlay { Circle().strokeBorder(isPicked ? Color.bwAccent : .clear, lineWidth: 2.5) }
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(SectionColor.name(color))
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }
}

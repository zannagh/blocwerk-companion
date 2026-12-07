import SwiftUI

/// "Styles": a toggle chip per style, as the web's style picker; the choice is a set.
struct StyleChips: View {
    @Binding var value: Int

    var body: some View {
        BWCard(title: "Styles") {
            FlowRow(spacing: BWSpace.m) {
                ForEach(BoulderStyleFlags.all, id: \.flag) { style in
                    let isOn = value & style.flag != 0
                    Button { value ^= style.flag } label: {
                        Label { Text(style.label) } icon: { BrowseIconImage(name: style.icon, size: 16) }
                            .bwFont(.chip)
                            .foregroundStyle(isOn ? Color.bwAccent : .bwText)
                            .padding(.vertical, BWSpace.m)
                            .padding(.horizontal, BWSpace.xl)
                            .background(isOn ? Color.bwAccentSoft : .bwBgSurface, in: .capsule)
                            .overlay { Capsule().strokeBorder(isOn ? Color.bwAccent : .bwBorder) }
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(style.description)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
        }
    }
}

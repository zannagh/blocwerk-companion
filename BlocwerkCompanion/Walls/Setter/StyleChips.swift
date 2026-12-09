import SwiftUI

/// "Styles" (or "Hold types"): a toggle chip per option, as the web's style and hold-type pickers; the choice is a
/// set of flags. `inferred` outlines the type the holds suggest while none is set, dashed as on the web. `kept` are
/// names the app cannot read (a newer style): shown as they are, not tappable, and left as they are by a save.
struct StyleChips: View {
    var title = "Styles"
    var options = BoulderStyleCatalog.builtIn.offered()
    @Binding var value: Int
    var inferred = 0
    var isDisabled = false
    var kept: [String] = []

    var body: some View {
        BWCard(title: title) {
            FlowRow(spacing: BWSpace.m) {
                ForEach(options, id: \.flag) { option in
                    chip(option)
                }
                ForEach(kept, id: \.self) { name in
                    BWChip(text: name)
                        .frame(minHeight: 44)
                        .accessibilityHint("Set on the web; kept as it is")
                }
            }
        }
    }

    private func chip(_ option: BoulderStyleOption) -> some View {
        let isOn = value & option.flag != 0
        let isInferred = !isOn && value == 0 && inferred & option.flag != 0
        return Button { value ^= option.flag } label: {
            Label { Text(option.label) } icon: { BrowseIconImage(name: option.icon, size: 16) }
                .bwFont(.chip)
                .foregroundStyle(isOn || isInferred ? Color.bwAccent : .bwText)
                .padding(.vertical, BWSpace.m)
                .padding(.horizontal, BWSpace.xl)
                .background(isOn ? Color.bwAccentSoft : .bwBgSurface, in: .capsule)
                .overlay {
                    Capsule().strokeBorder(
                        isOn || isInferred ? Color.bwAccent : .bwBorder,
                        style: StrokeStyle(lineWidth: 1, dash: isInferred ? [4, 3] : []))
                }
                .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .accessibilityHint(option.description)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

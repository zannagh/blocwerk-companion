import SwiftUI

/// The Add tool's options: what the next hold will be.
struct HoldAddOptions: View {
    @Binding var look: NewHoldLook

    var body: some View {
        Picker("Kind of the new hold", selection: $look.category) {
            Text("Hand").tag("Hand")
            Text("Foot").tag("Foot")
        }
        .pickerStyle(.segmented)
        .frame(width: 130)
        Slider(value: $look.radius, in: EditedHold.sizes)
            .frame(width: 100)
            .accessibilityLabel("Size of the new hold")
        colour
        material
        Toggle("Kickboard", systemImage: look.isOnKickboard ? "checkmark.square.fill" : "square", isOn: $look.isOnKickboard)
            .toggleStyle(.button)
            .buttonStyle(.plain)
            .bwFont(.compactButton)
            .foregroundStyle(.bwTextHeading)
            .frame(minHeight: 44)
            .accessibilityLabel("New hold on the kickboard")
            .accessibilityValue(look.isOnKickboard ? "On" : "Off")
    }

    private var colour: some View {
        Menu {
            Picker("Colour", selection: Binding(get: { look.color }, set: { look.paint($0) })) {
                Text(HoldPalette.displayName(nil)).tag(String?.none)
                ForEach(HoldPalette.all, id: \.key) { colour in
                    Text(colour.displayName).tag(String?.some(colour.key))
                }
            }
        } label: {
            menuLabel(HoldPalette.displayName(look.color)) {
                Circle()
                    .fill(look.color == nil ? Color.bwBgSurface : HoldPalette.fill(look.color, alpha: 1))
                    .frame(width: 16, height: 16)
                    .overlay { Circle().strokeBorder(.bwBorder) }
            }
        }
        .accessibilityLabel("Colour of the new hold")
        .accessibilityValue(HoldPalette.displayName(look.color))
    }

    private var material: some View {
        Menu {
            Picker("Material", selection: Binding(get: { look.material }, set: { look.make(of: $0) })) {
                ForEach(HoldEditorFields.materials, id: \.self) { name in
                    Text(name).tag(String?.some(name))
                }
                Text("Not set").tag(String?.none)
            }
        } label: {
            menuLabel(look.material ?? "No material") { EmptyView() }
        }
        .accessibilityLabel("Material of the new hold")
        .accessibilityValue(look.material ?? "Not set")
    }

    private func menuLabel(_ text: String, @ViewBuilder swatch: () -> some View) -> some View {
        HStack(spacing: BWSpace.xs) {
            swatch()
            Text(text).lineLimit(1)
            Image(systemName: "chevron.up.chevron.down").imageScale(.small)
        }
        .bwFont(.compactButton)
        .foregroundStyle(.bwTextHeading)
        .frame(minHeight: 44)
        .contentShape(.rect)
    }
}

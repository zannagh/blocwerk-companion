import SwiftUI

/// The picked hold's settings: hand or foot, colour, size (a circle only; an outline is changed on the web), the
/// kickboard, "Mark as changed" and delete.
struct HoldInspector: View {
    let hold: EditedHold
    let model: HoldEditorModel
    var tools: HoldToolsModel?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            Picker("Kind", selection: binding(\.category)) {
                Text("Hand").tag("Hand")
                Text("Foot").tag("Foot")
            }
            .pickerStyle(.segmented)
            colour
            if hold.shapePoints == nil {
                VStack(alignment: .leading, spacing: BWSpace.xs) {
                    Text("Size").bwFont(.secondary).foregroundStyle(.bwText)
                    Slider(value: binding(\.radius), in: 0.004...0.08)
                        .accessibilityValue("\(Int((hold.radius * 1_000).rounded())) per mille of the photo width")
                }
            } else {
                Text("This hold has an outline; it moves with the hold. Reshape it in the web's hold editor.")
                    .bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            // An added hold gets its kickboard once it is saved (the add does not carry it).
            if !hold.isNew {
                Toggle("On the kickboard", isOn: binding(\.isOnKickboard)).bwFont(.secondary)
            }
            if let tools, !hold.isNew, tools.step == .idle {
                HoldToolButtons(hold: hold, model: model, tools: tools)
            }
            HStack(spacing: BWSpace.m) {
                if !hold.isNew {
                    Button(model.marked.contains(hold.id) ? "Marked as changed" : "Mark as changed") { model.toggleMarked(hold.id) }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                        .accessibilityAddTraits(model.marked.contains(hold.id) ? .isSelected : [])
                }
                Spacer()
                Button("Delete hold", role: .destructive) { model.delete(hold.id) }
                    .buttonStyle(BWDangerButtonStyle(compact: true))
            }
        }
        .bwCard()
    }

    private var colour: some View {
        Menu {
            Button("No color") { model.change(hold.id) { $0.color = nil; $0.colorStillProposed = false } }
            ForEach(HoldPalette.all, id: \.key) { colour in
                Button(colour.displayName) {
                    model.change(hold.id) {
                        $0.color = colour.key
                        $0.colorStillProposed = false
                    }
                }
            }
        } label: {
            HStack {
                Circle().fill(HoldPalette.fill(hold.color, alpha: 1)).frame(width: 18, height: 18)
                Text("Color: \(HoldPalette.displayName(hold.color))\(hold.colorStillProposed ? " (proposed)" : "")")
                    .bwFont(.secondary).foregroundStyle(.bwText)
                Spacer()
                Image(systemName: "chevron.up.chevron.down").foregroundStyle(.bwTextSecondary)
            }
        }
    }

    private func binding<Value>(_ key: WritableKeyPath<EditedHold, Value>) -> Binding<Value> {
        Binding(get: { hold[keyPath: key] }, set: { value in model.change(hold.id) { $0[keyPath: key] = value } })
    }
}

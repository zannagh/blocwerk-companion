import SwiftUI

/// What "More" shows of the picked hold: name, hand or foot, grip type, colour, material, product, size (a circle only), the
/// kickboard, what it sits on and the boulders that use it.
struct HoldEditorFields: View {
    /// The instance's names, as it sends and takes them.
    static let gripTypes = ["Jug", "Crimp", "Sloper", "Pinch", "Pocket"]
    static let materials = ["PU", "PE", "DualTex", "Wood"]

    let hold: EditedHold
    let session: HoldEditorSession

    private var model: HoldEditorModel {
        session.model
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            HoldNameField(hold: hold, model: model).id(hold.id)
            Picker("Kind", selection: binding(\.category)) {
                Text("Hand").tag("Hand")
                Text("Foot").tag("Foot")
            }
            .pickerStyle(.segmented)
            if !hold.isFoot {
                choice("Grip type", Self.gripTypes, binding(\.handType))
            }
            if model.takesDirections, !hold.isNew {
                HoldDirectionRows(hold: hold, session: session)
            }
            FlowRow(spacing: BWSpace.xs) {
                HoldSwatches(selected: HoldPaint(color: hold.color)) { session.paintHold(hold.id, $0) }
            }
            choice("Material", Self.materials, material)
            if model.takesDirections, model.offers.products, !hold.isNew {
                HoldEditorProductRow(hold: hold, session: session).id(hold.id)
            }
            if hold.shapePoints == nil {
                size
            } else {
                Text("This hold has an outline; it moves with the hold. Reshape it with Shape.")
                    .bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            Toggle("On the kickboard", isOn: binding(\.isOnKickboard)).bwFont(.secondary)
            if model.offers.stacking {
                HoldBaseRow(hold: hold, session: session)
            }
            if model.offers.boulders {
                HoldBouldersRow(boulders: hold.boulders(in: model.uses))
            }
        }
    }

    private var size: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Size").bwFont(.secondary).foregroundStyle(.bwText)
            Slider(value: binding(\.radius), in: EditedHold.sizes) { isPulling in
                if isPulling {
                    model.beginStep()
                } else {
                    model.endStep()
                }
            }
            // Gone while a finger is still on it: its step ends too, or later edits would join it.
            .onDisappear { model.endStep() }
            .accessibilityLabel("Size")
            .accessibilityValue("\(Int((hold.radius * 1_000).rounded())) per mille of the photo width")
        }
    }

    /// One of the names, or none. A value this app does not know yet stays in the list, so it is neither lost nor hidden.
    private func choice(_ title: String, _ names: [String], _ selection: Binding<String?>) -> some View {
        let value = selection.wrappedValue
        return HStack {
            Text(title).bwFont(.secondary).foregroundStyle(.bwText)
            Spacer()
            WrappingMenu(name: title, value: value ?? "Not set") {
                Picker(title, selection: selection) {
                    Text("Not set").tag(String?.none)
                    ForEach(names + (value.map { names.contains($0) ? [] : [$0] } ?? []), id: \.self) { name in
                        Text(name).tag(String?.some(name))
                    }
                }
            }
        }
    }

    /// The colour goes along with the material.
    private var material: Binding<String?> {
        Binding(get: { hold.material }, set: { value in model.change(hold.id) { $0.make(of: value) } })
    }

    private func binding<Value>(_ key: WritableKeyPath<EditedHold, Value>) -> Binding<Value> {
        Binding(get: { hold[keyPath: key] }, set: { value in model.change(hold.id) { $0[keyPath: key] = value } })
    }
}

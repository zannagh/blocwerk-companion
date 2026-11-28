import SwiftUI

/// "Rules", as the web's rule card under the photo: all kickboard holds on, all feet of one colour (with the
/// swatches and how many holds of each the wall has), no match, and a custom rule.
struct SetterRulesCard: View {
    @Bindable var model: BoulderEditorModel

    @State private var colourRuleOn = false

    var body: some View {
        BWCard(title: "Rules") {
            Toggle("All kickboard holds are on", isOn: $model.kickboardFootholdsOn)
            Toggle("All feet of a specific colour", isOn: colourRule)
            if colourRuleOn {
                swatches
                colourHint
            }
            Toggle("No match", isOn: $model.noMatch)
            hint("Matching a hold is not allowed — no two hands, and no hand plus foot, on the same hold.")
            Text("Custom rule").bwFont(.small).foregroundStyle(.bwTextSecondary)
            BWInputField(title: "Anything else a climber should know", text: $model.customRule)
            hint("Optional, shown to climbers as plain text (up to \(BoulderEditorModel.customRuleLimit) characters).")
        }
        .toggleStyle(.switch)
        .bwFont(.secondary)
        .foregroundStyle(.bwText)
        .onAppear { colourRuleOn = model.footColorOnly != nil }
        .onChange(of: model.customRule) {
            if model.customRule.count > BoulderEditorModel.customRuleLimit {
                model.customRule = String(model.customRule.prefix(BoulderEditorModel.customRuleLimit))
            }
        }
    }

    private var colourRule: Binding<Bool> {
        Binding {
            colourRuleOn
        } set: { on in
            colourRuleOn = on
            model.footColorOnly = on ? (model.footColorOnly ?? HoldPalette.all.first?.key) : nil
        }
    }

    private var swatches: some View {
        FlowRow(spacing: BWSpace.m) {
            ForEach(HoldPalette.all, id: \.key) { colour in
                let count = model.holdCount(colour: colour.key)
                Button { model.footColorOnly = colour.key } label: {
                    Circle()
                        .fill(HoldPalette.rgb(colour.hex))
                        .frame(width: 30, height: 30)
                        .overlay { Circle().strokeBorder(model.footColorOnly == colour.key ? Color.bwAccent : .bwBorder, lineWidth: model.footColorOnly == colour.key ? 3 : 1) }
                        .opacity(count == 0 ? 0.35 : 1)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(colour.displayName), \(count) hold\(count == 1 ? "" : "s") on this wall")
                .accessibilityAddTraits(model.footColorOnly == colour.key ? .isSelected : [])
            }
        }
    }

    @ViewBuilder
    private var colourHint: some View {
        let name = HoldPalette.displayName(model.footColorOnly)
        hint("Every \(name) hold on the wall counts as a foothold. You can still add other individual footholds on top of this.")
        if let key = model.footColorOnly, model.holdCount(colour: key) == 0 {
            Text("No hold of that colour exists on this wall yet.").bwFont(.small).foregroundStyle(.bwWarningText)
        }
    }

    private func hint(_ text: String) -> some View {
        Text(text).bwFont(.small).foregroundStyle(.bwTextSecondary)
    }
}

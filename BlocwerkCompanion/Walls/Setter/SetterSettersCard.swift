import SwiftUI

/// "Setter(s)", as the web's card: tick everyone who set the boulder. On a create the reader is ticked already; on
/// a revise the ticks replace the boulder's setters, and nothing changes until one is ticked.
struct SetterSettersCard: View {
    let model: BoulderEditorModel

    var body: some View {
        if !model.setterOptions.isEmpty {
            BWCard(title: "Setter(s)") {
                Text(hint)
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                ForEach(model.setterOptions) { member in
                    Toggle(member.name, isOn: Binding(
                        get: { model.selectedSetters.contains(member.userId) },
                        set: { model.setSetter(member.userId, on: $0) }))
                        .bwFont(.body)
                        .tint(.bwAccent)
                }
            }
        }
    }

    private var hint: String {
        guard model.isRevise else {
            return "You're added as a setter by default. Add anyone else who set this boulder with you."
        }
        let now = model.currentSetBy.map { " Now: \($0)." } ?? ""
        return "Who set this boulder? Ticking these replaces the current setter list.\(now)"
    }
}

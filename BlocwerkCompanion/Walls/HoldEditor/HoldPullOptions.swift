import SwiftUI

/// The "Pull" tool's options: pull or squeeze, and what can be done with the chosen hold.
struct HoldPullOptions: View {
    @Bindable var session: HoldEditorSession

    private var chosen: EditedHold? {
        session.model.selected.flatMap { $0.isNew ? nil : $0 }
    }

    var body: some View {
        Picker("What to draw", selection: $session.pullMode) {
            Text("Pull").tag(HoldDirection.pull)
            Text("Squeeze").tag(HoldDirection.squeeze)
        }
        .pickerStyle(.segmented)
        .frame(width: 160)
        if session.pullMode == .squeeze {
            clear
            HoldOptionsHint(text: HoldEditorText.squeezeAcross)
        } else if chosen == nil {
            HoldOptionsHint(text: HoldEditorText.pullChoose)
        } else {
            HoldPullWays(session: session)
            clear
            Button("Done") { session.model.selectedId = nil }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .accessibilityLabel("Let go of this hold")
            HoldOptionsHint(text: HoldEditorText.pullAim)
        }
    }

    @ViewBuilder
    private var clear: some View {
        let direction = session.pullMode
        if let hold = chosen, hold[keyPath: direction.key] != nil {
            Button("Clear") { session.model.change(hold.id) { $0[keyPath: direction.key] = nil } }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .accessibilityLabel("Clear \(direction.title.lowercased())")
        }
    }
}

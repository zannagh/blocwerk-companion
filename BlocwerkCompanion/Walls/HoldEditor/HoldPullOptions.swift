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
            choosing
        } else {
            suggestion
            HoldPullWays(session: session)
            clear
            Button("Done") { session.model.selectedId = nil }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .accessibilityLabel("Let go of this hold")
            HoldOptionsHint(text: HoldEditorText.pullAim)
        }
    }

    @ViewBuilder
    private var choosing: some View {
        let suggested = session.suggestedPulls
        let sure = suggested.count(where: \.isSure)
        if sure > 0 {
            Button(HoldEditorText.keepSure(sure)) { session.keepSurePulls() }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
        HoldOptionsHint(text: HoldEditorText.suggestions(suggested) ?? HoldEditorText.pullChoose)
    }

    /// The chosen hold's; one that is drawn takes its place. The buttons come first, in view also on a small iPhone.
    @ViewBuilder
    private var suggestion: some View {
        if let suggested = chosen?.proposedPull {
            if suggested.direction != .unknown, suggested.direction != nil {
                Button("Keep") { session.keepSuggestedPull() }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .accessibilityLabel("Keep the suggested direction")
            }
            if session.model.endsSuggestions {
                Button("Remove") { session.removeSuggestedPull() }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .accessibilityLabel("Remove the suggestion")
            }
            HoldOptionsHint(text: HoldEditorText.suggestion(suggested))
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

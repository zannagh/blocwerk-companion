import SwiftUI

/// Today's single form: when the session began and how long it was, and the gym's boulders to tick off.
struct PastSessionForm: View {
    let model: PastSessionModel

    @FocusState private var isTyping: Bool

    var body: some View {
        PastTimesCard(model: model, isTyping: $isTyping)
            .task(id: model.day) { await model.boulders?.read(model.day) }
        if let boulders = model.boulders {
            PastBoulderPicker(model: boulders)
                .disabled(model.isAdding)
        }
        Button(model.isAdding ? "Adding..." : buttonTitle) {
            isTyping = false
            Task { await model.add() }
        }
        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        .disabled(model.isAdding || model.boulders?.isHolding == true)
    }

    private var buttonTitle: String {
        model.picks.isEmpty ? "Next: add climbs" : "Save with \(PastBoulderPicker.boulders(model.picks.count))"
    }
}

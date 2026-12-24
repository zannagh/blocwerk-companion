import SwiftUI

/// The picked hold's name. What is typed counts at once, so it can be saved without closing the keyboard; one visit to the
/// field is one step of undo.
struct HoldNameField: View {
    let hold: EditedHold
    let model: HoldEditorModel

    @FocusState private var isTyping: Bool

    var body: some View {
        BWInputField(title: "Name", text: Binding(
            get: { hold.name ?? "" },
            set: { text in model.change(hold.id) { $0.name = EditedHold.name(typed: text) } }))
            .focused($isTyping)
            .submitLabel(.done)
            .autocorrectionDisabled()
            .onChange(of: isTyping) {
                if isTyping {
                    model.beginStep()
                } else {
                    model.endStep()
                }
            }
            .onDisappear { model.endStep() }
    }
}

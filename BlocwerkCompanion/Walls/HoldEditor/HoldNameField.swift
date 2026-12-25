import SwiftUI

/// The picked hold's name. What is typed counts at once, so it can be saved without closing the keyboard; one visit to the
/// field is one step of undo.
struct HoldNameField: View {
    let hold: EditedHold
    let model: HoldEditorModel
    /// In the options row the field takes the keyboard as soon as it has a hold, and keeps it on the way to the next.
    var takesKeyboard = false

    @FocusState private var isTyping: Bool
    /// The keyboard has come for this hold.
    @State private var hadKeyboard = false

    var body: some View {
        BWInputField(title: "Name", text: Binding(
            get: { hold.name ?? "" },
            set: { text in model.rename(hold.id, to: EditedHold.name(typed: text)) }))
            .focused($isTyping)
            .submitLabel(.done)
            .autocorrectionDisabled()
            .onChange(of: isTyping) {
                model.endTyping()
                hadKeyboard = hadKeyboard || isTyping
            }
            .task(id: hold.id) { await arrive() }
    }

    private func arrive() async {
        model.endTyping()
        guard takesKeyboard else {
            return
        }
        hadKeyboard = isTyping
        isTyping = true
        // Chosen in the sheet of tools, the field is there before the sheet is gone, and may not get the keyboard yet.
        try? await Task.sleep(for: .milliseconds(600))
        // Closed with "Done" meanwhile, it stays closed.
        if !Task.isCancelled, !hadKeyboard {
            isTyping = true
        }
    }
}

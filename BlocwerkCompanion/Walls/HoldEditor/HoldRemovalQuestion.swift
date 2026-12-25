import SwiftUI

/// "Remove this hold?", for a hold that boulders use. Closing it any other way than with "Remove" keeps the hold.
struct HoldRemovalQuestion: ViewModifier {
    let session: HoldEditorSession

    func body(content: Content) -> some View {
        content.confirmationDialog(
            session.removal.map(HoldEditorText.removalTitle) ?? "", isPresented: isAsked, titleVisibility: .visible,
            presenting: session.removal
        ) { hold in
            Button("Remove", role: .destructive) { session.confirmRemoval(hold.id) }
            Button("Cancel", role: .cancel) { session.cancelRemoval() }
        } message: { hold in
            Text(HoldEditorText.removalMessage(hold.boulders(in: session.model.uses)))
        }
    }

    private var isAsked: Binding<Bool> {
        Binding(get: { session.removal != nil }, set: { if !$0 { session.cancelRemoval() } })
    }
}

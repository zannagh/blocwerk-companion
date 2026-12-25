import SwiftUI

/// "Remove this hold?", for a hold that boulders use. An alert and not a dialog beside a button: it is asked from the card
/// and from a tap on the photo, and it always shows its Cancel.
struct HoldRemovalQuestion: ViewModifier {
    let session: HoldEditorSession

    func body(content: Content) -> some View {
        content.alert(
            session.removal.map(HoldEditorText.removalTitle) ?? "", isPresented: isAsked, presenting: session.removal
        ) { hold in
            Button("Remove", role: .destructive) { session.confirmRemoval(hold.id) }
            Button("Cancel", role: .cancel) { session.cancelRemoval() }
        } message: { hold in
            Text(HoldEditorText.removalMessage(hold.copyBoulders(in: session.model.uses)))
        }
    }

    private var isAsked: Binding<Bool> {
        Binding(get: { session.removal != nil }, set: { if !$0 { session.cancelRemoval() } })
    }
}

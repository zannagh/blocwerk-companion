import SwiftUI

/// The panel's holds could not be read: nothing is edited without them, and they can be asked for again.
struct HoldUnreadNotice: View {
    let session: HoldEditorSession

    var body: some View {
        if session.isUnread {
            VStack(spacing: BWSpace.s) {
                BWNotice(text: "The holds of this photo could not be read.", kind: .danger)
                Button("Try again") { _ = session.readFirst() }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
            .padding(BWSpace.m)
        }
    }
}

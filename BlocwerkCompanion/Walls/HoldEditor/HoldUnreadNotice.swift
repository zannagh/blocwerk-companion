import SwiftUI

/// The panel's holds or its cropped photo could not be read: nothing is edited without them, and they can be asked for
/// again.
struct HoldUnreadNotice: View {
    let session: HoldEditorSession
    /// Reads the wall again, for its photos.
    let reload: () async -> Void

    var body: some View {
        if session.isUnread {
            notice("The holds of this photo could not be read.") { _ = session.readFirst() }
        } else if session.isPhotoOld, !session.isReadingChange {
            notice("The cropped photo could not be loaded.") { _ = session.holdForReopen(isCurrent: { false }, read: reload, open: {}) }
        }
    }

    private func notice(_ text: String, again: @escaping () -> Void) -> some View {
        VStack(spacing: BWSpace.s) {
            BWNotice(text: text, kind: .danger)
            Button("Try again", action: again)
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
        }
        .padding(BWSpace.m)
    }
}

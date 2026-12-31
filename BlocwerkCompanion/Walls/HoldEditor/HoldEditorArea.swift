import SwiftUI

/// The open panel's photo with its holds, or what there is to say while no panel is open.
struct HoldEditorArea: View {
    let wallId: UUID
    let session: HoldEditorSession?
    /// The open session's panel.
    let panel: WallPanel?
    let failure: String?
    /// Reads the wall again.
    let reload: () async -> Void

    var body: some View {
        if let session, let panel {
            HoldEditorWorkArea(source: .wall(wallId, sha: panel.sha), session: session)
                .disabled(session.isLocked)
                .modifier(HoldSharpPictureModifier(wallId: wallId, panel: panel, session: session))
                .overlay(alignment: .top) { HoldUnreadNotice(session: session, reload: reload) }
                // A panel opened anew starts over: its own stage and zoom.
                .id(ObjectIdentifier(session))
        } else {
            Group {
                if let failure {
                    BWNotice(text: failure, kind: .danger).padding(BWSpace.xl)
                } else {
                    BWLoadingText()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

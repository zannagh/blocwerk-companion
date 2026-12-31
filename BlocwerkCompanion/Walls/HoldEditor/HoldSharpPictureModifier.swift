import SwiftUI

/// Reads the scan view for the open photo and hands the session its scan zoom; a wall without one keeps the plain photo.
struct HoldSharpPictureModifier: ViewModifier {
    let wallId: UUID
    let panel: WallPanel
    let session: HoldEditorSession

    @Environment(\.wallDataSource) private var source
    @State private var reload = ScanViewReload()

    func body(content: Content) -> some View {
        content.task(id: panel.sha) {
            reload.reset()
            take(ScanViewAPI.savedDocument(wallId, source: source))
            let document = await ScanViewAPI.document(wallId, source: source)
            if !Task.isCancelled {
                take(document)
            }
        }
    }

    private func take(_ document: ScanViewDocument?) {
        Self.take(document, into: session, wallId: wallId, panel: panel, source: source, reload: reload)
    }

    /// The session keeps the source it is handed, so nothing in that source may keep the session.
    static func take(
        _ document: ScanViewDocument?, into session: HoldEditorSession, wallId: UUID, panel: WallPanel,
        source: (any WallDataSource)?, reload: ScanViewReload
    ) {
        session.sharpPicture = document?.panel(for: panel).map { scan in
            let readAgain: @MainActor @Sendable () async -> Void = { [weak session] in
                let document = await ScanViewAPI.document(wallId, source: source)
                if let session {
                    take(document, into: session, wallId: wallId, panel: panel, source: source, reload: reload)
                }
            }
            return HoldSharpSource(panel: scan) { sha in
                // A tile that is gone: the scan view is out of date, so it is asked for again (once per visit).
                await ScanViewAPI.file(wallId, sha: sha, source: source) {
                    await reload.tileMissing(readAgain)
                }
            }
        }
    }
}

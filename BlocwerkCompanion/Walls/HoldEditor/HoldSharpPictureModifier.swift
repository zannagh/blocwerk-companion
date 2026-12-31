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
        session.sharpPicture = document?.panel(for: panel).map { scan in
            let wallId = wallId, source = source, reload = reload
            let readAgain: @MainActor @Sendable () async -> Void = {
                take(await ScanViewAPI.document(wallId, source: source))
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

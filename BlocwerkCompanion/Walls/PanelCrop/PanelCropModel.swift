import Foundation
import Observation

/// "Crop panel photo", as the web's crop tool: the rectangle drawn on the photo as shown now, the holds it would cut,
/// saving (asking first when it cuts holds) and undoing a crop. The crop names the photo revision it was drawn on.
@MainActor
@Observable
final class PanelCropModel {
    let wallId: UUID
    let panelId: UUID
    private let client: APIClient
    var rect = PanelCropRect.full
    private(set) var state: PanelCropState?
    /// Set while the cut-off holds wait for "Crop anyway".
    private(set) var confirm: PanelCropPreview?
    /// The rectangle the warning is about; "Crop anyway" crops exactly this one, and the box is frozen meanwhile.
    private(set) var warned: PanelCropRect?
    /// A crop or undo was saved: the editor reads the panel again when the sheet closes.
    private(set) var changed = false
    var confirmsUndo = false
    private(set) var error: String?
    private(set) var done: String?
    private(set) var isBusy = false

    init(wallId: UUID, panelId: UUID, client: APIClient) {
        self.wallId = wallId
        self.panelId = panelId
        self.client = client
    }

    func load() async {
        await run { self.state = try await self.client.cropState(self.wallId, panelId: self.panelId) }
    }

    /// The holds (by centre) outside the rectangle, drawn red as the web does.
    func cut(_ holds: [EditedHold]) -> Set<UUID> {
        Set(holds.filter { !rect.contains(x: $0.x, y: $0.y) }.map(\.id))
    }

    func save() async {
        guard let revision = state?.photoRevision, !rect.isFull else {
            return
        }
        // The rectangle as sent: a drag while the request runs does not change what a warning is about.
        let sent = rect
        await run {
            let result = try await self.client.crop(self.wallId, panelId: self.panelId, PanelCropRequest(sent, photoRevision: revision))
            self.finish(result, sent: sent)
        }
    }

    func cropAnyway() async {
        guard let revision = state?.photoRevision, let warned else {
            return
        }
        await run {
            let request = PanelCropRequest(warned, photoRevision: revision, confirmRemovals: true)
            self.finish(try await self.client.crop(self.wallId, panelId: self.panelId, request), sent: warned)
        }
    }

    func undo() async {
        confirmsUndo = false
        await run {
            self.done = PanelCropText.undone(try await self.client.undoCrop(self.wallId, panelId: self.panelId))
            self.changed = true
        }
    }

    func cancelConfirm() {
        confirm = nil
        warned = nil
    }

    private func finish(_ result: PanelCropResult, sent: PanelCropRect) {
        if result.applied {
            confirm = nil
            warned = nil
            done = PanelCropText.cropped(result)
            changed = true
        } else {
            confirm = result.preview
            warned = sent
        }
    }

    private func run(_ work: () async throws -> Void) async {
        guard !isBusy else {
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            error = nil
            try await work()
        } catch APIError.rejected(let message) {
            error = message
            // A refusal (a newer photo, a running update) may mean the panel changed: its crop state is read again,
            // and a warning about the old photo no longer stands.
            confirm = nil
            warned = nil
            state = try? await client.cropState(wallId, panelId: panelId)
        } catch APIError.status(404) {
            error = "This instance does not let the app crop panel photos yet."
        } catch {
            self.error = "Could not reach the instance. Check your connection and try again."
        }
    }
}

import Foundation

/// Sending the prepared photos.
extension PanelPhotosModel {
    func canSend(_ plan: PanelPhotoPlan) -> Bool {
        plan.blockers.isEmpty && savedAt == nil && addsRunning == 0
    }

    /// Sends the photos and starts the update. They stay on this iPhone, marked as sent. `startingOver`: the wall was
    /// fully reset, which needs a new photo of every panel.
    func send(
        _ source: (any WallDataSource)?, reader: PanelPhotoOwner, startingOver: Bool = false,
        sender make: (any WallDataSource, PanelPhotoStore, [PanelCell]) -> PanelUpdateSender
    ) async {
        guard let source, let store, !isSending else {
            return
        }
        failure = nil
        updateFailure = nil
        guard access == .mine, draft.owner?.access(for: reader) == .mine else {
            failure = "These photos belong to another account."
            return
        }
        guard addsRunning == 0 else {
            failure = "A photo is still being saved. Send again in a moment."
            return
        }
        sentCount = 0
        defer { sentCount = nil }
        await reload(source)
        guard failure == nil, savedAt == nil, let plan else {
            failure = failure ?? PanelUpdateError.offline.errorDescription
            return
        }
        guard plan.blockers.isEmpty else {
            failure = plan.blockers.first
            return
        }
        guard !startingOver || plan.keepingPhoto.isEmpty else {
            failure = plan.startOverBlocker
            return
        }
        do {
            try await make(source, store, plan.livePlaces.map(\.cell)).send(
                draft, startingOver: startingOver, progress: { sentCount = $0 }, changed: { try adopt($0) })
            var sent = draft
            sent.sentAt = .now
            try keep(sent)
        } catch {
            failure = (error as? PanelUpdateError)?.errorDescription ?? "The photos could not be sent. Try again."
        }
    }

    private func adopt(_ sending: PanelPhotoDraft) throws {
        var changed = draft
        changed.adopt(sending)
        try keep(changed)
    }
}

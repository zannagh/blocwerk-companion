import Foundation

/// Deleting the activity's hangboard and pull-up rows (the instance has no route that deletes a whole activity).
extension ActivityDetailViewModel {
    /// Deletes the row, then reads the activity again; the lists that show it reload too.
    func deleteTraining(
        _ kind: TrainingKind, id: UUID, of activityId: UUID, from service: (any ActivityService)?,
        drafts: TrainingDraftStore = TrainingDraftStore()
    ) async {
        guard let service else {
            return
        }
        trainingError = nil
        do {
            switch kind {
            case .hangboard: try await service.deleteHangboard(id)
            case .pullups: try await service.deletePullups(id)
            }
        } catch is CancellationError {
            return
        } catch {
            trainingError = ActivityError.message(for: error, doing: "delete the session")
            return
        }
        // A set of it that still waits on this iPhone would bring it back.
        drafts.remove(instance: service.cacheIdentity) { $0.savedId == id }
        NotificationCenter.default.post(name: .activityEdited, object: nil)
        await load(activityId, from: service)
    }
}

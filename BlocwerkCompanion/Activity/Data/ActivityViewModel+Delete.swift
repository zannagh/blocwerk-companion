import Foundation

/// Deleting an activity from the lists (`DELETE /api/v1/me/activities/{id}`).
extension ActivityViewModel {
    /// Deletes it and reloads. A 405, or a 404 for an activity that is still there, means the instance is older than
    /// the route: the rows stop offering the delete and say why. A 404 for one that is gone just reloads.
    func deleteActivity(_ id: UUID, drafts: TrainingDraftStore = TrainingDraftStore()) async {
        let trainings = await waitingTrainings(of: id, drafts)
        do {
            try await service.deleteActivity(id)
        } catch is CancellationError {
            return
        } catch APIError.status(405) {
            refuseDeletes()
            return
        } catch APIError.status(404) {
            endSavedSessions(drafts)
            await load()
            if content?.activities.contains(where: { $0.id == id }) == true {
                refuseDeletes()
            } else {
                drop(trainings, drafts)
            }
            return
        } catch {
            notice = ActivityError.message(for: error, doing: "delete the activity")
            return
        }
        endSavedSessions(drafts)
        drop(trainings, drafts)
        NotificationCenter.default.post(name: .activityEdited, object: nil)
        await load()
    }

    /// The training screen would go on with a session that was in the activity, and save its sets again.
    private func endSavedSessions(_ drafts: TrainingDraftStore) {
        drafts.remove(instance: service.cacheIdentity) { $0.sent == true }
    }

    /// The activity's sessions a set still waits for here; it would bring them back. Asked before the delete, which is the
    /// last time the instance can tell. Empty when it cannot: a session is not dropped on a guess.
    private func waitingTrainings(of id: UUID, _ drafts: TrainingDraftStore) async -> Set<UUID> {
        let waiting = Set(drafts.all(instance: service.cacheIdentity).filter(\.isUnsent).compactMap(\.savedId))
        guard !waiting.isEmpty, let detail = try? await service.activity(id) else {
            return []
        }
        return waiting.intersection(detail.hangboard.map(\.id) + detail.pullups.map(\.id))
    }

    private func drop(_ trainings: Set<UUID>, _ drafts: TrainingDraftStore) {
        drafts.remove(instance: service.cacheIdentity) { $0.savedId.map(trainings.contains) == true }
    }

    private func refuseDeletes() {
        canDeleteActivities = false
        notice = "This instance cannot delete activities yet."
    }

    /// What a row's swipe deletes with; nil where the instance cannot delete activities.
    var activityDelete: ((UUID) -> Void)? {
        guard canDeleteActivities else {
            return nil
        }
        return { [weak self] id in
            Task { await self?.deleteActivity(id) }
        }
    }
}

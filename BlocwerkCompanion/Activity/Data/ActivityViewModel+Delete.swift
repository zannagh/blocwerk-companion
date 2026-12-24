import Foundation

/// Deleting an activity from the lists (`DELETE /api/v1/me/activities/{id}`).
extension ActivityViewModel {
    /// Deletes it and reloads. A 405, or a 404 for an activity that is still there, means the instance is older than
    /// the route: the rows stop offering the delete and say why. A 404 for one that is gone just reloads.
    func deleteActivity(_ id: UUID, drafts: TrainingDraftStore = TrainingDraftStore()) async {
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
            }
            return
        } catch {
            notice = ActivityError.message(for: error, doing: "delete the activity")
            return
        }
        endSavedSessions(drafts)
        NotificationCenter.default.post(name: .activityEdited, object: nil)
        await load()
    }

    /// The training screen would go on with a session that was in the activity, and save its sets again.
    private func endSavedSessions(_ drafts: TrainingDraftStore) {
        drafts.remove(instance: service.cacheIdentity) { $0.sent == true }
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

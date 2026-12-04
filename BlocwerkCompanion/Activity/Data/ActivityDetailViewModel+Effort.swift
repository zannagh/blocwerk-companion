import Foundation

/// Saving an activity's effort rating.
extension ActivityDetailViewModel {
    /// Sets or, with nil, clears the rating. A 404 is either an activity that is gone or an instance without the
    /// route; the activity is read again to tell them apart, and the control goes away on such an instance.
    func saveEffort(_ id: UUID, rating: Int?, to service: (any ActivityService)?) async {
        guard let service, !isSavingEffort else {
            return
        }
        isSavingEffort = true
        effortError = nil
        defer { isSavingEffort = false }
        do {
            try await service.setEffort(id, rating: rating)
            show(effort: ActivityEffort(rating: rating), of: id)
            NotificationCenter.default.post(name: .activityEdited, object: nil)
        } catch is CancellationError {
            return
        } catch APIError.status(404) {
            await recoverFromNotFound(id, from: service)
        } catch {
            effortError = ActivityError.message(for: error, doing: "save the effort")
        }
    }

    private func recoverFromNotFound(_ id: UUID, from service: any ActivityService) async {
        do {
            guard try await service.activity(id) != nil else {
                state = .loaded(nil)
                return
            }
            show(effort: .unsupported, of: id)
            effortError = "This instance cannot save effort ratings yet."
        } catch is CancellationError {
            return
        } catch {
            effortError = ActivityError.message(for: error, doing: "save the effort")
        }
    }

    private func show(effort: ActivityEffort, of id: UUID) {
        guard case .loaded(let loaded) = state, var detail = loaded, detail.id == id else {
            return
        }
        detail.effort = effort
        state = .loaded(detail)
    }
}

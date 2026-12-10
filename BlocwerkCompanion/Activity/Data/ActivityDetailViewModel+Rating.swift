import Foundation

/// Saving how good the session was (1 to 5 stars), the same rating the session's end asks for.
extension ActivityDetailViewModel {
    /// Sets or, with nil, clears the session rating. A 404 is either an activity that is gone or an instance without
    /// the route; the activity is read again to tell them apart, and the stars go away on such an instance.
    func saveRating(_ id: UUID, rating: Int?, to service: (any ActivityService)?) async {
        guard let service, !isSavingRating else {
            return
        }
        isSavingRating = true
        ratingError = nil
        defer { isSavingRating = false }
        do {
            try await service.setSessionRating(id, rating: rating)
            show(rating: SessionRating(rating: rating), of: id)
            NotificationCenter.default.post(name: .activityEdited, object: nil)
        } catch is CancellationError {
            return
        } catch APIError.status(404) {
            await recoverRatingFromNotFound(id, from: service)
        } catch {
            ratingError = ActivityError.message(for: error, doing: "save the rating")
        }
    }

    private func recoverRatingFromNotFound(_ id: UUID, from service: any ActivityService) async {
        do {
            guard try await service.activity(id) != nil else {
                state = .loaded(nil)
                return
            }
            show(rating: .unsupported, of: id)
            ratingError = "This instance cannot save session ratings yet."
        } catch is CancellationError {
            return
        } catch {
            ratingError = ActivityError.message(for: error, doing: "save the rating")
        }
    }

    private func show(rating: SessionRating, of id: UUID) {
        guard case .loaded(let loaded) = state, var detail = loaded, detail.id == id else {
            return
        }
        detail.sessionRating = rating
        state = .loaded(detail)
    }
}

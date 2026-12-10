import Foundation
import Observation

/// Rating a session that has just ended: effort and session rating, each saved as it is tapped.
@MainActor
@Observable
final class SessionEndModel {
    let activityId: UUID
    private(set) var effort: ActivityEffort
    private(set) var rating: SessionRating
    private(set) var isSaving = false
    private(set) var effortError: String?
    private(set) var ratingError: String?

    init(activity: ActivityDetail) {
        activityId = activity.id
        effort = activity.effort
        rating = activity.sessionRating
    }

    var isRated: Bool {
        effort.rating != nil || rating.rating != nil
    }

    func save(effort value: Int?, to service: (any ActivityService)?) async {
        effortError = await run(service, "save the effort") { try await $0.setEffort(activityId, rating: value) }
        if effortError == nil {
            effort = ActivityEffort(rating: value)
            NotificationCenter.default.post(name: .activityEdited, object: nil)
        }
    }

    func save(rating value: Int?, to service: (any ActivityService)?) async {
        ratingError = await run(service, "save the rating") { try await $0.setSessionRating(activityId, rating: value) }
        if ratingError == nil {
            rating = SessionRating(rating: value)
            NotificationCenter.default.post(name: .activityEdited, object: nil)
        }
    }

    /// Why it did not work; nil once saved.
    private func run(
        _ service: (any ActivityService)?, _ action: String, _ work: (any ActivityService) async throws -> Void
    ) async -> String? {
        guard let service, !isSaving else {
            return "Could not \(action). Try again."
        }
        isSaving = true
        defer { isSaving = false }
        do {
            try await work(service)
            return nil
        } catch {
            return ActivityError.message(for: error, doing: action)
        }
    }
}

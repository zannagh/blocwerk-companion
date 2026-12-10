import Foundation
import Observation

/// One activity's page: loads it and saves its length, effort rating and session rating.
@MainActor
@Observable
final class ActivityDetailViewModel {
    var state = ActivityLoadState<ActivityDetail?>.loading
    private(set) var isSaving = false
    private(set) var saved = false
    private(set) var saveError: String?
    var isSavingEffort = false
    var effortError: String?
    var isSavingRating = false
    var ratingError: String?
    /// Why the last delete of a training row failed.
    var trainingError: String?

    func load(_ id: UUID, from service: (any ActivityService)?) async {
        guard let service else {
            state = .failed("Sign in to see your activity.")
            return
        }
        effortError = nil
        ratingError = nil
        do {
            state = .loaded(try await service.activity(id))
        } catch is CancellationError {
            return
        } catch {
            state = .failed(ActivityError.message(for: error, doing: "load this activity"))
        }
    }

    /// Sets the length (0 to 1440 minutes, as the instance allows); the page then shows what the instance stored.
    func saveDuration(_ id: UUID, minutes: Int, to service: (any ActivityService)?) async {
        guard let service, !isSaving else {
            return
        }
        isSaving = true
        saved = false
        saveError = nil
        defer { isSaving = false }
        do {
            state = .loaded(try await service.setDuration(id, minutes: min(max(minutes, 0), 1_440)))
            saved = true
            NotificationCenter.default.post(name: .activityEdited, object: nil)
        } catch is CancellationError {
            return
        } catch {
            saveError = ActivityError.message(for: error, doing: "save the length")
        }
    }
}

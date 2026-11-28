import Foundation
import Observation

/// One activity's page.
@MainActor
@Observable
final class ActivityDetailViewModel {
    private(set) var state = ActivityLoadState<ActivityDetail?>.loading

    func load(_ id: UUID, from service: (any ActivityService)?) async {
        guard let service else {
            state = .failed("Sign in to see your activity.")
            return
        }
        do {
            state = .loaded(try await service.activity(id))
        } catch is CancellationError {
            return
        } catch {
            state = .failed(ActivityError.message(for: error, doing: "load this activity"))
        }
    }
}

import Foundation
import Observation

/// Which update of a wall there is to show.
@MainActor
@Observable
final class WallUpdateModel {
    private(set) var run: UpdateRunState?
    private(set) var isRead = false
    private(set) var failure: String?

    /// The run with something to show here: its review, its work, or how it ended. Kept once found, so a later read
    /// does not take a review away.
    var shown: UpdateRunState? {
        guard let run, run.waitsForReview || run.isWorking || run.status == UpdateRunState.done || run.status == UpdateRunState.failed else {
            return nil
        }
        return run
    }

    /// Photos are still being added, or it was not started yet.
    var isBeforeReview: Bool {
        run.map { shown == nil && $0.status != UpdateRunState.discarded } ?? false
    }

    func load(_ wallId: UUID, from client: APIClient?) async {
        guard let client else {
            return
        }
        do {
            let found = try await client.currentUpdateRun(wallId)
            guard !Task.isCancelled else {
                return
            }
            (run, isRead, failure) = (found, true, nil)
        } catch {
            if !Task.isCancelled {
                failure = ActivityError.message(for: error, doing: "load the update")
            }
        }
    }
}

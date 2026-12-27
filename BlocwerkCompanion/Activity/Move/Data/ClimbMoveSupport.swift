import Foundation
import Observation

/// The instances that answered a bare 404 or 405 to "change the day" in this run: an older server, so "Change" is hidden
/// there. A 404 with a sentence is a refusal ("Climb not found.") and says nothing of the routes. Only remembered until
/// the app restarts, so an instance that was updated is found again.
@MainActor
@Observable
final class ClimbMoveSupport {
    static let shared = ClimbMoveSupport()

    private var older: Set<String> = []

    func isOlder(_ service: any ActivityService) -> Bool {
        older.contains(service.cacheIdentity)
    }

    func markOlder(_ service: any ActivityService) {
        older.insert(service.cacheIdentity)
    }

    /// For tests: the next try asks the instance again.
    func forget() {
        older = []
    }

    /// Without a message, such an answer is an instance that does not have the routes.
    nonisolated static func isOlderServer(_ error: any Error) -> Bool {
        if case APIError.status(let code) = error {
            return code == 404 || code == 405
        }
        return false
    }
}

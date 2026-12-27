import Foundation
import Observation

/// The instances that answered a bare 404 or 405 to "change day or length" in this run: an older server, so the button is
/// hidden there. A 404 with a sentence ("Session not found.") is a refusal and says nothing of the routes. Only
/// remembered until the app restarts, so an instance that was updated is found again.
@MainActor
@Observable
final class SessionTimeSupport {
    static let shared = SessionTimeSupport()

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
}

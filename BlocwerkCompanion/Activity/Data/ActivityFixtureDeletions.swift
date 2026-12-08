import Foundation
import Synchronization

/// The fixture activities deleted while the app runs (`FixtureActivityService` is rebuilt with every view update),
/// so a delete in a UI test takes the row off the list as a server would.
enum ActivityFixtureDeletions {
    private static let deleted = Mutex<Set<UUID>>([])

    static func delete(_ id: UUID) {
        _ = deleted.withLock { $0.insert(id) }
    }

    static func keeps(_ id: UUID) -> Bool {
        !deleted.withLock { $0.contains(id) }
    }
}

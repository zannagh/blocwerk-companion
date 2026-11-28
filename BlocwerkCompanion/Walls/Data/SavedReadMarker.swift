import Foundation
import Synchronization

/// Notes, for one read of a wall or the wall list, that a part came from what this iPhone saved because the
/// instance could not be reached, and how old the oldest such part is. Carried as a task local, so the concurrent
/// document fetches of one read all report to it.
final class SavedReadMarker: Sendable {
    @TaskLocal static var current: SavedReadMarker?

    private let oldest = Mutex<Date?>(nil)

    var savedAt: Date? {
        oldest.withLock { $0 }
    }

    func note(_ date: Date) {
        oldest.withLock { current in
            current = min(current ?? date, date)
        }
    }
}

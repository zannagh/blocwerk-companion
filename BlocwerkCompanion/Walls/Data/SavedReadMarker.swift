import Foundation
import Synchronization

/// Notes, for one read of a wall or the wall list, that a part came from what this iPhone saved because the
/// instance could not be reached, and how old the oldest such part is. Carried as a task local, so the concurrent
/// document fetches of one read all report to it.
final class SavedReadMarker: Sendable {
    @TaskLocal static var current: SavedReadMarker?

    private let oldest = Mutex<Date?>(nil)
    private let index = Mutex(false)

    var savedAt: Date? {
        oldest.withLock { $0 }
    }

    /// The wall's index was among them: its photos and holds are those of the saved copy.
    var isIndexSaved: Bool {
        index.withLock { $0 }
    }

    func note(_ date: Date, isIndex: Bool = false) {
        if isIndex {
            index.withLock { $0 = true }
        }
        oldest.withLock { current in
            current = min(current ?? date, date)
        }
    }
}

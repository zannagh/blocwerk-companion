import Foundation
import Synchronization

/// How often each scan file folder was cleared, so a download that began before a sign-out does not write into the
/// folder again after it was removed.
enum ScanFileGenerations {
    private static let counts = Mutex<[String: Int]>([:])

    static func current(_ store: ShaFileStore) -> Int {
        counts.withLock { $0[store.folder.path(), default: 0] }
    }

    /// Removes the folder; saves begun before this are dropped.
    static func removeAll(_ store: ShaFileStore) {
        counts.withLock { $0[store.folder.path(), default: 0] += 1 }
        store.removeAll()
        ScanFileBudget.cleared(store)
    }
}

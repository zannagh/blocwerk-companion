import Foundation
import Synchronization

/// The bytes in each scan file folder: counted once by a listing, then kept up to date by the saves, so a save under the
/// cap touches nothing but its own file. Past the cap the folder is trimmed (least recently used first) and counted
/// again. A file saved twice, or purged by the system, only makes the count high, which costs one early trim.
enum ScanFileBudget {
    private static let totals = Mutex<[String: Int]>([:])
    private static let listings = Mutex<[String: Int]>([:])

    /// Counts `bytes` just written to `store` under `key`, trimming the folder when the count is unknown or past the cap.
    static func saved(_ bytes: Int, in store: ShaFileStore, capBytes: Int, keeping key: String) {
        let path = store.folder.path()
        let total = totals.withLock { totals -> Int? in
            guard let known = totals[path] else {
                return nil
            }
            totals[path] = known + bytes
            return known + bytes
        }
        if let total, total <= capBytes {
            return
        }
        listings.withLock { $0[path, default: 0] += 1 }
        let left = store.trim(toBytes: capBytes, keeping: key)
        totals.withLock { $0[path] = left }
    }

    /// The folder is gone: it holds nothing now.
    static func cleared(_ store: ShaFileStore) {
        totals.withLock { $0[store.folder.path()] = 0 }
    }

    /// How often the folder was listed (tests).
    static func listingCount(of store: ShaFileStore) -> Int {
        listings.withLock { $0[store.folder.path(), default: 0] }
    }
}

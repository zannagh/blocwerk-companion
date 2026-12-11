import Foundation
import Synchronization

/// The bytes in each scan file folder: counted once by a listing, then kept up to date by the saves, so a save under the
/// cap touches nothing but its own file. Past the cap the folder is trimmed (least recently used first) and what the
/// trim found gone is taken off the count, so a save made during the listing stays counted. A file saved twice, purged
/// by the system, or both listed and added, only makes the count high, which costs one early trim.
enum ScanFileBudget {
    private static let totals = Mutex<[String: Int]>([:])
    private static let listings = Mutex<[String: Int]>([:])
    /// One trim (or clearing) at a time: two at once would both take the same files off the count.
    private static let trimming = Mutex(false)

    /// Counts `bytes` just written to `store` under `key`, trimming the folder when the count is unknown or past the cap.
    /// `duringListing` runs between the listing and its result being counted (tests).
    static func saved(
        _ bytes: Int, in store: ShaFileStore, capBytes: Int, keeping key: String, duringListing: () -> Void = {}
    ) {
        let path = store.folder.path()
        let (isCounted, total) = totals.withLock { totals in
            let isCounted = totals[path] != nil
            totals[path, default: 0] += bytes
            return (isCounted, totals[path, default: 0])
        }
        if isCounted, total <= capBytes {
            return
        }
        trimming.withLock { _ in
            listings.withLock { $0[path, default: 0] += 1 }
            let before = totals.withLock { $0[path, default: 0] }
            let left = store.trim(toBytes: capBytes, keeping: key)
            duringListing()
            // `before - left` is what was evicted, plus whatever the count was too high by.
            totals.withLock { $0[path, default: 0] -= before - left }
        }
    }

    /// The folder is gone: it holds nothing now.
    static func cleared(_ store: ShaFileStore) {
        trimming.withLock { _ in
            totals.withLock { $0[store.folder.path()] = 0 }
        }
    }

    /// The bytes counted in the folder; nil before its first save (tests).
    static func total(of store: ShaFileStore) -> Int? {
        totals.withLock { $0[store.folder.path()] }
    }

    /// How often the folder was listed (tests).
    static func listingCount(of store: ShaFileStore) -> Int {
        listings.withLock { $0[store.folder.path(), default: 0] }
    }
}

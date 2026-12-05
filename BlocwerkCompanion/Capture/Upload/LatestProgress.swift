import Foundation
import Synchronization

/// The newest progress of one run, set from any thread: a report older than the one kept (by its number) is dropped,
/// and the screen reads whatever is newest when it gets to it, so an older value never shows last.
final class LatestProgress: Sendable {
    private let value = Mutex<ScanUploadProgress?>(nil)

    func set(_ progress: ScanUploadProgress) {
        value.withLock {
            if ($0?.sequence ?? Int.min) < progress.sequence {
                $0 = progress
            }
        }
    }

    var current: ScanUploadProgress? {
        value.withLock { $0 }
    }
}

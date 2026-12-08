import Foundation
import Synchronization

/// What a refused answer said besides its error: the `Retry-After` a chunk's free-space refusal may carry.
final class ScanAnswerNote: Sendable {
    private let stored = Mutex<Int?>(nil)

    var retryAfter: Int? {
        get { stored.withLock { $0 } }
        set { stored.withLock { $0 = newValue } }
    }
}

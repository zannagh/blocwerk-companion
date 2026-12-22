import Foundation
@testable import Blocwerk

/// Holds the first write until the test lets it go, and answers it as a key that stopped working.
actor HeldMarkWriter: MarkWriter {
    private var waiting: CheckedContinuation<Void, Never>?
    private(set) var isHolding = false
    private var letsGo = false

    func send(_ mark: QueuedMark) async -> MarkOutcome {
        isHolding = true
        // Only the first: a queue that wrongly keeps this sender must fail its test, not wait forever.
        if !letsGo {
            await withCheckedContinuation { waiting = $0 }
        }
        return .signedOut
    }

    func letGo() {
        letsGo = true
        waiting?.resume()
        waiting = nil
    }
}

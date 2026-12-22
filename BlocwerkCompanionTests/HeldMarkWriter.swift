import Foundation
@testable import Blocwerk

/// Holds the first write until the test lets it go, then answers it.
actor HeldMarkWriter: MarkWriter {
    private var waiting: CheckedContinuation<Void, Never>?
    private(set) var isHolding = false
    private var letsGo = false
    private let answer: MarkOutcome

    init(_ answer: MarkOutcome = .signedOut) {
        self.answer = answer
    }

    func send(_ mark: QueuedMark) async -> MarkOutcome {
        isHolding = true
        // Only the first: a queue that wrongly keeps this sender must fail its test, not wait forever.
        if !letsGo {
            await withCheckedContinuation { waiting = $0 }
        }
        return answer
    }

    func letGo() {
        letsGo = true
        waiting?.resume()
        waiting = nil
    }
}

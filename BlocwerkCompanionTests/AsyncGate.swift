import Foundation
import Synchronization

/// Lets a test hold one call until it says so: `wait` parks, `requested` returns once something is parked, `release`
/// lets it go.
final class AsyncGate: Sendable {
    private struct State {
        var waiting: CheckedContinuation<Void, Never>?
        var released = false
        var requesters: [CheckedContinuation<Void, Never>] = []
    }

    private let state = Mutex(State())

    func wait() async {
        await withCheckedContinuation { continuation in
            let requesters = state.withLock { state -> [CheckedContinuation<Void, Never>] in
                if state.released {
                    continuation.resume()
                    return []
                }
                state.waiting = continuation
                defer { state.requesters = [] }
                return state.requesters
            }
            requesters.forEach { $0.resume() }
        }
    }

    func requested() async {
        await withCheckedContinuation { continuation in
            state.withLock { state in
                if state.waiting != nil {
                    continuation.resume()
                } else {
                    state.requesters.append(continuation)
                }
            }
        }
    }

    func release() {
        let waiting = state.withLock { state -> CheckedContinuation<Void, Never>? in
            state.released = true
            defer { state.waiting = nil }
            return state.waiting
        }
        waiting?.resume()
    }
}

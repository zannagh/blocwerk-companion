import Foundation

/// The fixtures' writer (debug screenshots): there is no instance, so every write waits in the queue.
struct UnsentMarkWriter: MarkWriter {
    func send(_ mark: QueuedMark) async -> MarkOutcome {
        .retry
    }
}

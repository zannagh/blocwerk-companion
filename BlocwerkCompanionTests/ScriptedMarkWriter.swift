import Foundation
import Synchronization
@testable import Blocwerk

/// Answers mark writes from a script, in order; past the script every write is applied. Records what was sent.
final class ScriptedMarkWriter: MarkWriter, Sendable {
    private let outcomes: Mutex<[MarkOutcome]>
    let sent = Mutex<[QueuedMark]>([])

    init(_ outcomes: [MarkOutcome]) {
        self.outcomes = Mutex(outcomes)
    }

    func send(_ mark: QueuedMark) async -> MarkOutcome {
        sent.withLock { $0.append(mark) }
        return outcomes.withLock { $0.isEmpty ? .applied : $0.removeFirst() }
    }
}

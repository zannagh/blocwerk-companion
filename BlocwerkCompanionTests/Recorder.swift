import Foundation
import Synchronization

/// Collects values from concurrent callbacks; `cancelAfter` cancels a task once that many arrived.
final class Recorder<Value: Sendable>: Sendable {
    private let values = Mutex<[Value]>([])

    var all: [Value] {
        values.withLock { $0 }
    }

    func add(_ value: Value) -> Int {
        values.withLock {
            $0.append(value)
            return $0.count
        }
    }
}

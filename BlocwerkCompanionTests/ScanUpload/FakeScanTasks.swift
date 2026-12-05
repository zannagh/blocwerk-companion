import Foundation
import Synchronization
@testable import Blocwerk

/// A background session the test drives: it lists running tasks (those set, and those started), can hold the lookup
/// until released, and ends tasks when told.
final class FakeScanTasks: ScanTaskRunning {
    private struct State {
        var running: [ScanRunningTask] = []
        var started: [ScanRunningTask] = []
        var cancelled: [Int] = []
        var cancelledOrigins: [String?] = []
        var nextId = 100
        var holdLookup = false
        var held: [CheckedContinuation<Void, Never>] = []
        var finished: (@Sendable (ScanTaskKey, Int, Result<ScanFileAnswer, any Error>) -> Void)?
    }

    private let state = Mutex(State())

    var started: [ScanRunningTask] { state.withLock { $0.started } }
    var cancelled: [Int] { state.withLock { $0.cancelled } }
    var cancelledOrigins: [String?] { state.withLock { $0.cancelledOrigins } }

    func setRunning(_ tasks: [ScanRunningTask]) {
        state.withLock { $0.running = tasks }
    }

    func holdLookups() {
        state.withLock { $0.holdLookup = true }
    }

    func releaseLookups() {
        let held = state.withLock { s in
            s.holdLookup = false
            defer { s.held = [] }
            return s.held
        }
        held.forEach { $0.resume() }
    }

    var lookupsWaiting: Int { state.withLock { $0.held.count } }

    /// Ends the file's task: the given one, else the one running for the file.
    func end(_ key: ScanTaskKey, taskId: Int? = nil, _ result: Result<ScanFileAnswer, any Error>) {
        let (finished, id) = state.withLock { s in
            (s.finished, taskId ?? s.running.first { $0.key == key }?.id ?? -1)
        }
        finished?(key, id, result)
    }

    func cancelAll(origin: String?) async {
        state.withLock { s in
            s.cancelledOrigins.append(origin)
            s.running.removeAll { origin == nil || $0.key.origin == origin }
        }
    }

    func setHandlers(
        progress: @escaping @Sendable (ScanTaskKey, Int64) -> Void,
        finished: @escaping @Sendable (ScanTaskKey, Int, Result<ScanFileAnswer, any Error>) -> Void
    ) {
        state.withLock { $0.finished = finished }
    }

    func running() async -> [ScanRunningTask] {
        await withCheckedContinuation { continuation in
            let hold = state.withLock { s in
                if s.holdLookup {
                    s.held.append(continuation)
                }
                return s.holdLookup
            }
            if !hold {
                continuation.resume()
            }
        }
        return state.withLock { $0.running }
    }

    func start(_ request: URLRequest, file: URL, key: ScanTaskKey) -> Int {
        state.withLock { s in
            s.nextId += 1
            let task = ScanRunningTask(id: s.nextId, key: key, allowsExpensive: request.allowsExpensiveNetworkAccess)
            s.started.append(task)
            s.running.append(task)
            return task.id
        }
    }

    func cancel(taskId: Int) {
        state.withLock { s in
            s.cancelled.append(taskId)
            s.running.removeAll { $0.id == taskId }
        }
    }
}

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
        var nextId = 100
        var holdLookup = false
        var held: [CheckedContinuation<Void, Never>] = []
        var finished: (@Sendable (ScanTaskKey, Int, Result<ScanFileAnswer, any Error>) -> Void)?
        var progress: (@Sendable (ScanTaskKey, Int64) -> Void)?
        var cancelAllCalls: [(gateHeld: Bool, chainsLeft: Int)] = []
    }

    private let state = Mutex(State())
    let chainGate = ScanChainGate()
    /// Where the test keeps chains: each stop of many records how many were still there as it cancelled.
    let chainRoot: URL?

    init(chainRoot: URL? = nil) {
        self.chainRoot = chainRoot
    }

    /// For each stop of many: whether the gate was held, and the chains left, as it cancelled.
    var cancelAllCalls: [(gateHeld: Bool, chainsLeft: Int)] { state.withLock { $0.cancelAllCalls } }

    var started: [ScanRunningTask] { state.withLock { $0.started } }
    var cancelled: [Int] { state.withLock { $0.cancelled } }

    func setRunning(_ tasks: [ScanRunningTask]) {
        state.withLock { $0.running = tasks }
    }

    func holdLookups() {
        state.withLock { $0.holdLookup = true }
    }

    /// Lets the held lookups go; `keepHolding` holds the ones that come next too.
    func releaseLookups(keepHolding: Bool = false) {
        let held = state.withLock { s in
            s.holdLookup = keepHolding
            defer { s.held = [] }
            return s.held
        }
        held.forEach { $0.resume() }
    }

    var lookupsWaiting: Int { state.withLock { $0.held.count } }

    /// Ends the file's task (it runs no more): the given one, else the one running for the file.
    func end(_ key: ScanTaskKey, taskId: Int? = nil, _ result: Result<ScanFileAnswer, any Error>) {
        let (finished, id) = state.withLock { s in
            let id = taskId ?? s.running.first { $0.key == key }?.id ?? -1
            s.running.removeAll { $0.id == id }
            return (s.finished, id)
        }
        finished?(key, id, result)
    }

    /// A task the session started by itself (the next chunk of a file).
    func add(_ task: ScanRunningTask) {
        state.withLock { $0.running.append(task) }
    }

    var runningKeys: [ScanTaskKey] { state.withLock { $0.running.map(\.key) } }

    func cancelAll(where matches: @escaping @Sendable (ScanTaskKey) -> Bool) async {
        let chains = chainRoot.map { root in
            (FileManager.default.subpaths(atPath: root.path(percentEncoded: false)) ?? []).filter { $0.hasSuffix(".chain") }.count
        } ?? 0
        let held = chainGate.isHeld
        state.withLock { $0.cancelAllCalls.append((held, chains)) }
        state.withLock { s in
            s.running.removeAll { matches($0.key) }
        }
    }

    func setHandlers(
        progress: @escaping @Sendable (ScanTaskKey, Int64) -> Void,
        finished: @escaping @Sendable (ScanTaskKey, Int, Result<ScanFileAnswer, any Error>) -> Void
    ) {
        state.withLock {
            $0.finished = finished
            $0.progress = progress
        }
    }

    /// The file's task has sent `bytes` of its body.
    func report(_ key: ScanTaskKey, sent bytes: Int64) {
        state.withLock { $0.progress }?(key, bytes)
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

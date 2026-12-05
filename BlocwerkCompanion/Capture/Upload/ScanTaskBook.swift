import Foundation

/// What the background sender keeps (always behind its lock): who waits for which file, and which task each send
/// started. A waiter is registered before anything is looked up or started, so an end can never come before it.
struct ScanTaskBook {
    typealias Waiter = CheckedContinuation<ScanFileAnswer, any Error>

    private var waiters: [ScanTaskKey: [UUID: Waiter]] = [:]
    private var progress: [ScanTaskKey: [UUID: @Sendable (Int64) -> Void]] = [:]
    /// The task a send started, by the send's token.
    private var owned: [UUID: Int] = [:]

    mutating func wait(_ key: ScanTaskKey, token: UUID, _ waiter: Waiter, progress handler: @escaping @Sendable (Int64) -> Void) {
        waiters[key, default: [:]][token] = waiter
        progress[key, default: [:]][token] = handler
    }

    func isWaiting(_ key: ScanTaskKey, token: UUID) -> Bool {
        waiters[key]?[token] != nil
    }

    /// The send started a task: a cancel of that send stops it, unless another send waits for it too.
    mutating func own(_ taskId: Int, token: UUID) {
        owned[token] = taskId
    }

    func progressHandlers(_ key: ScanTaskKey) -> [@Sendable (Int64) -> Void] {
        Array((progress[key] ?? [:]).values)
    }

    /// The file's task ended: everyone waiting for it gets the answer (or the error).
    mutating func finish(_ key: ScanTaskKey, with result: Result<ScanFileAnswer, any Error>) -> [() -> Void] {
        progress[key] = nil
        let ended = waiters.removeValue(forKey: key) ?? [:]
        ended.keys.forEach { owned[$0] = nil }
        return ended.values.map { waiter in { waiter.resume(with: result) } }
    }

    /// One send was cancelled: its waiter gets the cancellation, and the task it started is to be stopped when nobody
    /// else waits for it. Answers the resume to run and the task to cancel.
    mutating func cancel(_ key: ScanTaskKey, token: UUID) -> (resume: (() -> Void)?, stop: Int?) {
        progress[key]?[token] = nil
        let waiter = waiters[key]?.removeValue(forKey: token)
        let taskId = owned.removeValue(forKey: token)
        let othersWait = !(waiters[key]?.isEmpty ?? true)
        return (waiter.map { w in { w.resume(throwing: CancellationError()) } }, othersWait ? nil : taskId)
    }
}

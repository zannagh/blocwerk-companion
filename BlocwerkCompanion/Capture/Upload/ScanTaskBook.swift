import Foundation

/// What the background sender keeps (always behind its lock): who waits for which file, and which task each send
/// started or took over. A waiter is registered before anything is looked up or started, so an end can never come
/// before it. An end reaches only the sends of that very task: the end of a task cancelled by a pause or a switch of
/// the mobile data rule never resolves the newer send of the same file.
struct ScanTaskBook {
    typealias Waiter = CheckedContinuation<ScanFileAnswer, any Error>

    private var waiters: [ScanTaskKey: [UUID: Waiter]] = [:]
    private var progress: [ScanTaskKey: [UUID: @Sendable (Int64) -> Void]] = [:]
    /// The task a send started or took over, by the send's token.
    private var owned: [UUID: Int] = [:]

    mutating func wait(_ key: ScanTaskKey, token: UUID, _ waiter: Waiter, progress handler: @escaping @Sendable (Int64) -> Void) {
        waiters[key, default: [:]][token] = waiter
        progress[key, default: [:]][token] = handler
    }

    func isWaiting(_ key: ScanTaskKey, token: UUID) -> Bool {
        waiters[key]?[token] != nil
    }

    mutating func own(_ taskId: Int, token: UUID) {
        owned[token] = taskId
    }

    func progressHandlers(_ key: ScanTaskKey) -> [@Sendable (Int64) -> Void] {
        Array((progress[key] ?? [:]).values)
    }

    /// Task `taskId` of the file ended. It reaches the sends that own it, and a send still looking for its task, unless
    /// the end is a cancellation (only a pause or a rule switch cancels, and those never concern a newer send).
    /// Answers the resumes to run.
    mutating func finish(_ key: ScanTaskKey, taskId: Int, with result: Result<ScanFileAnswer, any Error>) -> [() -> Void] {
        let cancelled = Self.isCancellation(result)
        let reached = (waiters[key] ?? [:]).filter { token, _ in
            owned[token].map { $0 == taskId } ?? !cancelled
        }
        for token in reached.keys {
            waiters[key]?[token] = nil
            progress[key]?[token] = nil
            owned[token] = nil
        }
        if waiters[key]?.isEmpty == true {
            waiters[key] = nil
            progress[key] = nil
        }
        return reached.values.map { waiter in { waiter.resume(with: result) } }
    }

    /// One send was cancelled: its waiter gets the cancellation, and the task it started is to be stopped when nobody
    /// else waits for it. Answers the resume to run and the task to cancel.
    mutating func cancel(_ key: ScanTaskKey, token: UUID) -> (resume: (() -> Void)?, stop: Int?) {
        progress[key]?[token] = nil
        let waiter = waiters[key]?.removeValue(forKey: token)
        let taskId = owned.removeValue(forKey: token)
        let othersWait = taskId.map { id in owned.values.contains(id) } ?? false
        return (waiter.map { w in { w.resume(throwing: CancellationError()) } }, othersWait ? nil : taskId)
    }

    private static func isCancellation(_ result: Result<ScanFileAnswer, any Error>) -> Bool {
        guard case .failure(let error) = result else {
            return false
        }
        return (error as? URLError)?.code == .cancelled || error is CancellationError
    }
}

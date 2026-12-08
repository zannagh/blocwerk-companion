import Foundation

/// The background session under the scan sender, behind a seam so the sender's bookkeeping can be tested without the
/// system. Ends of tasks and progress go to the handlers.
protocol ScanTaskRunning: AnyObject, Sendable {
    /// Held while a stop or the launch sweep runs: the session then starts no next chunk by itself.
    var chainGate: ScanChainGate { get }
    func setHandlers(
        progress: @escaping @Sendable (ScanTaskKey, Int64) -> Void,
        finished: @escaping @Sendable (ScanTaskKey, Int, Result<ScanFileAnswer, any Error>) -> Void)
    /// The tasks still running or suspended, also those started before a relaunch.
    func running() async -> [ScanRunningTask]
    /// Starts sending `file`; answers the task's id.
    func start(_ request: URLRequest, file: URL, key: ScanTaskKey) -> Int
    func cancel(taskId: Int)
    /// Stops every task whose file `matches`: those of an instance whose key is no longer signed in, or of a scan
    /// that was deleted. Returns once every such task has been told to stop.
    func cancelAll(where matches: @escaping @Sendable (ScanTaskKey) -> Bool) async
}

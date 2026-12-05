import Foundation

/// The background session under the scan sender, behind a seam so the sender's bookkeeping can be tested without the
/// system. Ends of tasks and progress go to the handlers.
protocol ScanTaskRunning: AnyObject, Sendable {
    func setHandlers(
        progress: @escaping @Sendable (ScanTaskKey, Int64) -> Void,
        finished: @escaping @Sendable (ScanTaskKey, Int, Result<ScanFileAnswer, any Error>) -> Void)
    /// The tasks still running or suspended, also those started before a relaunch.
    func running() async -> [ScanRunningTask]
    /// Starts sending `file`; answers the task's id.
    func start(_ request: URLRequest, file: URL, key: ScanTaskKey) -> Int
    func cancel(taskId: Int)
    /// Stops every task of an instance (`https://host[:port]`), or every task: its requests carry a key that is no
    /// longer the one signed in. Returns once every such task has been told to stop.
    func cancelAll(origin: String?) async
}

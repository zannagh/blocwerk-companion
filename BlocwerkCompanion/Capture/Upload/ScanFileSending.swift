import Foundation

/// Sends one package file from disk with a request made by `ScanUploadAPI.fileRequest`. Throws for a request that got
/// no answer (no connection, time-out); an answer of any status comes back as it is.
protocol ScanFileSending: Sendable {
    func send(
        _ request: URLRequest, file: ScanUploadFile, progress: @escaping @Sendable (Int64) -> Void
    ) async throws -> ScanFileAnswer

    /// Waits for every task still sending part or all of `file` of the scan (from before a relaunch or a pause), so
    /// the instance's byte count is asked only once nothing else adds to it. Cancelling the wait stops those tasks.
    func finishRunning(scanId: UUID, file: String) async throws
}

extension ScanFileSending {
    /// A sender without tasks of its own that outlive a run has nothing to wait for.
    func finishRunning(scanId: UUID, file: String) async throws {}
}

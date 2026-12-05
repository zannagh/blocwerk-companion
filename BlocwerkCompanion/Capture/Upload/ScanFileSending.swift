import Foundation

/// Sends one package file from disk with a request made by `ScanUploadAPI.fileRequest`. Throws for a request that got
/// no answer (no connection, time-out); an answer of any status comes back as it is.
protocol ScanFileSending: Sendable {
    func send(
        _ request: URLRequest, file: ScanUploadFile, progress: @escaping @Sendable (Int64) -> Void
    ) async throws -> ScanFileAnswer
}

import Foundation

/// Sends upload bodies from disk. The real one is a background `URLSession`, which keeps sending while the app is
/// suspended; tests use a fake.
protocol UploadTransport: AnyObject, Sendable {
    /// Called for progress and for the end of each job, from any thread.
    func setHandler(_ handler: @escaping @Sendable (UploadEvent) -> Void)
    func start(jobId: UUID, request: URLRequest, bodyFile: URL)
    func cancel(jobId: UUID)
    /// The jobs the system is still sending or has finished while the app was away.
    func runningJobs() async -> Set<UUID>
}

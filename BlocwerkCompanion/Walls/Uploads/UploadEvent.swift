import Foundation

/// What a transport reports about a job.
enum UploadEvent: Sendable {
    case progress(jobId: UUID, fraction: Double)
    /// `status` is nil when no answer came (the connection failed, or the task was cancelled).
    case finished(jobId: UUID, status: Int?, body: Data?, retryAfter: Int?, error: (any Error)?)
}

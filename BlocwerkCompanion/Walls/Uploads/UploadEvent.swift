import Foundation

/// What a transport reports about a job.
enum UploadEvent: Sendable {
    case progress(jobId: UUID, fraction: Double)
    case finished(UploadOutcome)
}

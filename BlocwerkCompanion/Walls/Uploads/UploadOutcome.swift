import Foundation

/// How an upload ended, written to disk by the transport's delegate the moment the system reports it, before the
/// system is told the events are done. The app may be relaunched only for this: the outcome waits in the file until
/// the center has applied it, so a late success is never lost or marked interrupted.
struct UploadOutcome: Codable, Equatable, Sendable {
    let jobId: UUID
    /// nil when no answer came.
    let status: Int?
    let body: Data?
    let retryAfter: Int?
    /// The final response came from another origin than the request: a redirect the system followed on its own.
    let wasRedirectedOffOrigin: Bool
    /// A transport error (the connection failed, the task was cancelled) when there was no answer.
    let errorCode: Int?
    let errorIsCancellation: Bool
    /// Refused only for the header of the build that made the task (the app was updated in between).
    var wasSentByOlderApp: Bool? = nil
}

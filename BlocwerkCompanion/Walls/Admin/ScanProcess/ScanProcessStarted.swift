import Foundation

/// The answer to starting the processing: the job it queued.
struct ScanProcessStarted: Decodable, Sendable {
    let jobId: UUID?
}

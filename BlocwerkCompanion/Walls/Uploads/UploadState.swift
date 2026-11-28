import Foundation

/// Where an upload is: waiting, on its way, sent, or stopped with a sentence.
enum UploadState: Codable, Equatable, Sendable {
    case queued
    case uploading
    case done
    /// `permanent`: a retry can never succeed (a refused file, the quota), so the job offers only Dismiss.
    case failed(message: String, permanent: Bool)
}

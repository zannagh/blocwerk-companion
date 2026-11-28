import Foundation

/// One upload: the file as the instance should get it, kept on disk until it is sent. Its `id` is the replay key
/// (`clientRequestId`), so a retry, also after the app was relaunched, cannot store it twice.
struct UploadJob: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let target: UploadTarget
    /// The instance's cache identity: a job belongs to the instance it was made for.
    let instance: String
    /// What the list calls it: the clip or photo's name.
    let title: String
    /// The multipart body on disk, ready to send.
    let bodyFile: URL
    let boundary: String
    let byteCount: Int64
    var state: UploadState = .queued
    /// 0 to 1 while it is uploading; not saved.
    var progress: Double = 0
    let createdAt: Date

    private enum CodingKeys: String, CodingKey {
        case id, target, instance, title, bodyFile, boundary, byteCount, state, createdAt
    }

    var isActive: Bool {
        state == .queued || state == .uploading
    }

    var canRetry: Bool {
        if case .failed(_, let permanent) = state {
            return !permanent
        }
        return false
    }
}

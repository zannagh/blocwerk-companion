import Foundation

/// One upload: the file as the instance should get it, kept on disk until it is sent. Its `id` is the replay key
/// (`clientRequestId`), so a retry, also after the app was relaunched, cannot store it twice.
struct UploadJob: Codable, Equatable, Identifiable, OwnedByReader, Sendable {
    let id: UUID
    let target: UploadTarget
    /// The instance's cache identity: a job runs only on the instance it was made for.
    let instance: String
    /// That instance's address, for "waiting for …".
    let instanceHost: String
    /// What the list calls it: the clip or photo's name.
    let title: String
    /// The multipart body's name in the uploads folder; never an absolute path.
    let bodyFileName: String
    let boundary: String
    let byteCount: Int64
    var state: UploadState = .queued
    /// 0 to 1 while it is uploading; not saved.
    var progress: Double = 0
    let createdAt: Date
    var ownerId: UUID?
    var ownerTag: String?

    init(
        id: UUID, target: UploadTarget, instance: String, instanceHost: String = "", title: String, bodyFile: URL,
        boundary: String, byteCount: Int64, state: UploadState = .queued, progress: Double = 0, createdAt: Date
    ) {
        self.id = id
        self.target = target
        self.instance = instance
        self.instanceHost = instanceHost
        self.title = title
        bodyFileName = bodyFile.lastPathComponent
        self.boundary = boundary
        self.byteCount = byteCount
        self.state = state
        self.progress = progress
        self.createdAt = createdAt
    }

    private enum CodingKeys: String, CodingKey {
        case id, target, instance, instanceHost, title, bodyFileName, boundary, byteCount, state, createdAt, ownerId, ownerTag
    }

    /// Resolved at use, in the uploads folder of this launch.
    var bodyFile: URL {
        UploadFiles.file(named: bodyFileName)
    }

    var isActive: Bool {
        state == .queued || state == .uploading
    }

    /// Under way, or stopped and still to be sent: what a sign-out would lose.
    var isUnsent: Bool {
        isActive || canRetry
    }

    var canRetry: Bool {
        if case .failed(_, let permanent) = state {
            return !permanent
        }
        return false
    }
}

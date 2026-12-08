import Foundation

/// The instance's answer to a begin, a commit or a state read of a scan upload: which files it still misses and
/// whether it has received the whole scan.
struct ScanServerState: Decodable, Equatable, Sendable {
    static let uploading = "uploading"
    static let received = "received"

    var scanId: UUID
    var wallId: UUID
    var status: String
    var stage: String?
    var missing: [String]
    var totalFiles: Int
    var totalBytes: Int64
    var receivedBytes: Int64
    /// The most one pack of small files may carry; nil from an instance that does not take packs.
    var maxPackBytes: Int64?

    var isReceived: Bool {
        status == Self.received
    }
}

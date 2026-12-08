import Foundation

/// One chunk of a large file, cut out to a file of its own: a background task sends from a file, and the chunk's file
/// must outlive the app while the system sends it.
struct ScanChunkFile: Equatable, Sendable {
    var url: URL
    var bytes: Int64
    var sha256: String
}

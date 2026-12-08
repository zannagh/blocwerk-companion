import Foundation

/// The next chunk of a file, ready for the background session to send: its task's name, its request and its file.
struct ScanChunkStep: Sendable {
    var key: ScanTaskKey
    var request: URLRequest
    var file: URL
}

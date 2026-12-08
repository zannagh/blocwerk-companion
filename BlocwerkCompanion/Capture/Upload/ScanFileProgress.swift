import Foundation

/// How much of one file the instance holds (`GET …/files/{name}`, and the answer to each chunk).
struct ScanFileProgress: Decodable, Equatable, Sendable {
    static let received = "received"

    var bytes: Int64
    var receivedBytes: Int64
    var status: String

    var isReceived: Bool {
        status == Self.received
    }

    static func read(_ data: Data) -> ScanFileProgress? {
        try? JSONDecoder().decode(ScanFileProgress.self, from: data)
    }
}

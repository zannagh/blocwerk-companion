import Foundation

/// One chunk of a file of a scan: `start` up to, not including, `end`.
struct ScanChunkSpan: Sendable {
    var file: ScanUploadFile
    var start: Int64
    var end: Int64
    var scanId: UUID
}

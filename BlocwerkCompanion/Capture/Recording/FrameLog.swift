import Foundation

/// Appends one JSON line per video frame. Not Sendable: owned by the recorder actor.
final class FrameLog {
    private let handle: FileHandle
    private let encoder = JSONEncoder()

    private(set) var byteCount = 0

    init(url: URL) throws {
        try Data().write(to: url)
        handle = try FileHandle(forWritingTo: url)
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    }

    func append(_ record: FrameRecord) throws {
        var line = try encoder.encode(record)
        line.append(UInt8(ascii: "\n"))
        try handle.write(contentsOf: line)
        byteCount += line.count
    }

    func close() throws {
        try handle.close()
    }
}

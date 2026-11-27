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

    /// Either the whole line is added or nothing.
    func append(_ record: FrameRecord) throws {
        var line = try encoder.encode(record)
        line.append(UInt8(ascii: "\n"))
        do {
            try handle.write(contentsOf: line)
        } catch {
            try? truncate(to: byteCount)
            throw error
        }
        byteCount += line.count
    }

    /// Takes back everything after the first `count` bytes.
    func truncate(to count: Int) throws {
        try handle.truncate(atOffset: UInt64(count))
        try handle.seek(toOffset: UInt64(count))
        byteCount = count
    }

    func close() throws {
        try handle.close()
    }
}

import Foundation

/// Appends each frame as one JSON line while recording, so an interrupted recording keeps its
/// frames without rewriting the whole manifest. A hidden file: not part of the package, not
/// exported, removed when the recording closes. Not Sendable: owned by the recorder actor.
final class FrameJournal {
    static let fileName = ".frames.jsonl"

    private let handle: FileHandle
    private let encoder = JSONEncoder()

    init(url: URL) throws {
        try Data().write(to: url)
        handle = try FileHandle(forWritingTo: url)
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    }

    func append(_ frame: FrameEntry) throws {
        var line = try encoder.encode(frame)
        line.append(UInt8(ascii: "\n"))
        try handle.write(contentsOf: line)
    }

    func close() {
        try? handle.close()
    }
}

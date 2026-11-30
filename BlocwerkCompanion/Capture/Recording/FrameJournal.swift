import Foundation

/// Appends each frame as one JSON line while recording, so an interrupted recording keeps its
/// frames without rewriting the whole manifest. A hidden file: not part of the package, not
/// exported, removed when the recording closes. Not Sendable: owned by the recorder actor.
///
/// A line's number is its frame's index (the depth files are named by it), so a failed append
/// must not move later lines: what it left in the file is cut off, and its line is written
/// again before the next one.
final class FrameJournal {
    static let fileName = ".frames.jsonl"

    private let handle: FileHandle
    private let write: (FileHandle, Data) throws -> Void
    private let encoder = JSONEncoder()
    /// The length of the lines written completely.
    private var offset: UInt64 = 0
    /// The lines not in the file yet.
    private var pending = Data()
    private var needsTruncate = false

    init(
        url: URL,
        write: @escaping (FileHandle, Data) throws -> Void = { try $0.write(contentsOf: $1) }
    ) throws {
        try Data().write(to: url)
        handle = try FileHandle(forWritingTo: url)
        self.write = write
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    }

    func append(_ frame: FrameEntry) throws {
        let encoded = Result { try encoder.encode(frame) }
        // A frame that cannot be encoded keeps its line, empty.
        pending.append((try? encoded.get()) ?? Data())
        pending.append(UInt8(ascii: "\n"))
        try flush()
        _ = try encoded.get()
    }

    private func flush() throws {
        // Also moves the write position back to the end of the last complete line.
        if needsTruncate {
            try handle.truncate(atOffset: offset)
            needsTruncate = false
        }
        do {
            try write(handle, pending)
        } catch {
            needsTruncate = true
            if (try? handle.truncate(atOffset: offset)) != nil {
                needsTruncate = false
            }
            throw error
        }
        offset += UInt64(pending.count)
        pending = Data()
    }

    func close() {
        try? handle.close()
    }
}

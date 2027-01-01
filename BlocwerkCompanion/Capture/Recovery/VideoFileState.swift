import Foundation

/// How far the writer got with a video file, read from the file's own blocks. A closed file ends with its index
/// (`moov`). One cut off has an index meant to be continued (`mvex` in it) and, every 5 s, a further piece of it.
enum VideoFileState: Equatable, Sendable {
    /// Closed as it should be: it holds every frame it was given.
    case closed
    /// The writer failed or the app ended: the last seconds are missing.
    case cutOff
    /// Cut off before the first index, or not there: no frame can be got out of it.
    case noIndex

    static func of(_ url: URL) throws -> VideoFileState {
        guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else {
            return .noIndex
        }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        let blocks = try blocks(in: file, from: 0, to: file.seekToEnd())
        guard let index = blocks.first(where: { $0.kind == "moov" }) else {
            return .noIndex
        }
        let isContinued = try Self.blocks(in: file, from: index.start + 8, to: index.end).contains { $0.kind == "mvex" }
        return index == blocks.last && !isContinued ? .closed : .cutOff
    }

    private struct Block: Equatable {
        var kind: String
        var start: UInt64
        var end: UInt64
    }

    /// The blocks that begin in this part of the file. The last one of a file cut off may end behind it.
    private static func blocks(in file: FileHandle, from start: UInt64, to end: UInt64) throws -> [Block] {
        var blocks: [Block] = []
        var start = start
        while start + 8 <= end {
            try file.seek(toOffset: start)
            guard let head = try file.read(upToCount: 16), head.count >= 8 else {
                break
            }
            var size = number(head.prefix(4))
            if size == 1, head.count == 16 {
                size = number(head.suffix(8))
            }
            // 0 stands for "up to the end"; less than its own head is no block.
            let next = size == 0 ? end : start.addingReportingOverflow(size).partialValue
            guard size == 0 || size >= 8, next > start else {
                break
            }
            let kind = String(decoding: head.dropFirst(4).prefix(4), as: UTF8.self)
            blocks.append(Block(kind: kind, start: start, end: next))
            start = next
        }
        return blocks
    }

    private static func number(_ bytes: Data) -> UInt64 {
        bytes.reduce(0) { $0 << 8 | UInt64($1) }
    }
}

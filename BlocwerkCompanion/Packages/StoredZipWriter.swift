import Foundation
import zlib

/// Writes a zip archive whose entries are stored, not compressed: the video is already
/// compressed, and a stored archive can be read without unpacking. Not Sendable: one writer
/// per archive.
final class StoredZipWriter {
    private let handle: FileHandle
    private var entries: [ZipEntry] = []
    private var offset: UInt64 = 0

    init(url: URL) throws {
        try Data().write(to: url)
        handle = try FileHandle(forWritingTo: url)
    }

    /// Copies a file into the archive in pieces, without loading it whole.
    func add(file: URL, as name: String) throws {
        let start = offset
        var entry = ZipEntry(name: name, offset: try Self.small(start), date: Self.modificationDate(of: file))
        try write(entry.localHeader())
        let source = try FileHandle(forReadingFrom: file)
        defer { try? source.close() }
        var crc = crc32(0, nil, 0)
        var size: UInt64 = 0
        var more = true
        while more {
            try Task.checkCancellation()
            try autoreleasepool {
                let chunk = try source.read(upToCount: 1 << 20) ?? Data()
                crc = chunk.withUnsafeBytes { crc32(crc, $0.bindMemory(to: Bytef.self).baseAddress, uInt($0.count)) }
                size += UInt64(chunk.count)
                try write(chunk)
                more = !chunk.isEmpty
            }
        }
        entry.crc = UInt32(crc)
        entry.size = try Self.small(size)
        // The sizes and checksum are known only now: fill them into the local header.
        try handle.seek(toOffset: start)
        try handle.write(contentsOf: entry.localHeader())
        try handle.seek(toOffset: offset)
        entries.append(entry)
    }

    func close() throws {
        let directoryStart = offset
        for entry in entries {
            try write(entry.centralHeader())
        }
        var end = ZipBytes()
        end.append32(0x0605_4b50)
        end.append16(0)
        end.append16(0)
        end.append16(UInt16(entries.count))
        end.append16(UInt16(entries.count))
        end.append32(try Self.small(offset - directoryStart))
        end.append32(try Self.small(directoryStart))
        end.append16(0)
        try write(end.data)
        try handle.close()
    }

    private func write(_ data: Data) throws {
        try handle.write(contentsOf: data)
        offset += UInt64(data.count)
    }

    private static func small(_ value: UInt64) throws -> UInt32 {
        guard value < UInt64(UInt32.max) else {
            throw ArchiveError.tooLarge
        }
        return UInt32(value)
    }

    private static func modificationDate(of file: URL) -> Date {
        (try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? Date()
    }
}

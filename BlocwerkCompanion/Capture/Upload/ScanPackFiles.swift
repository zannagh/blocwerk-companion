import CryptoKit
import Foundation

/// Writes a pack as the instance reads it: 8 bytes (big-endian) with the index's length, the JSON index
/// `[{name, offset, bytes, sha256}]` (offsets from the first byte after the index, files back to back), then the files.
/// Next to the chunk files (`ScanChunkFiles.root/<scanId>/`) as `pack-<id>.pack`, named by its files like its task, so
/// one an app kill left is found again (and kept while its task still sends it, else swept at launch). Removed once its
/// request is answered.
enum ScanPackFiles {
    private struct Entry: Encodable {
        var name: String
        var offset: Int64
        var bytes: Int64
        var sha256: String
    }

    /// A short id of the pack's files (their names, in order), the same for the same pack every time.
    static func id(_ files: [ScanUploadFile]) -> String {
        SHA256.hash(data: Data(files.map(\.name).joined(separator: "\n").utf8)).prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    static func fileName(id: String) -> String {
        "pack-\(id).pack"
    }

    static func write(_ files: [ScanUploadFile], scanId: UUID, root: URL = ScanChunkFiles.root) throws -> ScanPackFile {
        var offset: Int64 = 0
        let index = files.map { file in
            defer { offset += file.bytes }
            return Entry(name: file.name, offset: offset, bytes: file.bytes, sha256: file.sha256)
        }
        let json = try JSONEncoder().encode(index)
        var head = Data(count: 8)
        head.withUnsafeMutableBytes { $0.storeBytes(of: UInt64(json.count).bigEndian, as: UInt64.self) }
        let folder = ScanChunkFiles.folder(scanId: scanId, root: root)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        ScanChunkFiles.excludeFromBackup(root)
        // Written aside, then put in place in one step: a task still sending the same pack keeps reading whole bytes.
        let part = folder.appending(path: "pack-\(UUID().uuidString.lowercased()).part")
        let url = folder.appending(path: fileName(id: id(files)))
        FileManager.default.createFile(atPath: part.path(percentEncoded: false), contents: head + json)
        do {
            try append(files, to: part)
            _ = try FileManager.default.replaceItemAt(url, withItemAt: part)
        } catch {
            try? FileManager.default.removeItem(at: part)
            throw error
        }
        return ScanPackFile(url: url, bytes: Int64(8 + json.count) + offset, names: files.map(\.name))
    }

    private static func append(_ files: [ScanUploadFile], to url: URL) throws {
        let out = try FileHandle(forWritingTo: url)
        defer { try? out.close() }
        try out.seekToEnd()
        for file in files {
            let data = try Data(contentsOf: file.url)
            guard data.count == file.bytes else {
                throw ScanUploadError.package("\(file.name) is missing on this device or has changed.")
            }
            try out.write(contentsOf: data)
        }
    }

    static func remove(_ pack: ScanPackFile) {
        try? FileManager.default.removeItem(at: pack.url)
    }
}

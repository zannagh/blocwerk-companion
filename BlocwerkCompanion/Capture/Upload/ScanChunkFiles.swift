import CryptoKit
import Foundation

/// The chunk files of large scan files, in `Application Support/ScanChunks/<scanId>/` (never purged while the system
/// sends them, never in the backup). Each is removed once its chunk is answered, and a scan's folder goes when its upload
/// is received or taken off the list.
enum ScanChunkFiles {
    static var root: URL {
        URL.applicationSupportDirectory.appending(path: "ScanChunks", directoryHint: .isDirectory)
    }

    /// Cuts `start..<end` of `file` out to its own file and hashes it.
    static func write(_ file: ScanUploadFile, scanId: UUID, start: Int64, end: Int64, root: URL = root) throws -> ScanChunkFile {
        let folder = root.appending(path: scanId.uuidString.lowercased(), directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        excludeFromBackup(root)
        let handle = try FileHandle(forReadingFrom: file.url)
        defer { try? handle.close() }
        try handle.seek(toOffset: UInt64(start))
        let data = try handle.read(upToCount: Int(end - start)) ?? Data()
        guard data.count == end - start else {
            throw ScanUploadError.package("\(file.name) is shorter on this device than its manifest says.")
        }
        // "~" never appears in a package name, so no two names meet here.
        let url = folder.appending(path: "\(file.name.replacingOccurrences(of: "/", with: "~"))-\(start).chunk")
        try data.write(to: url, options: .atomic)
        let sha = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        return ScanChunkFile(url: url, bytes: end - start, sha256: sha)
    }

    static func remove(_ chunk: ScanChunkFile) {
        try? FileManager.default.removeItem(at: chunk.url)
    }

    static func removeAll(scanId: UUID, root: URL = root) {
        try? FileManager.default.removeItem(at: root.appending(path: scanId.uuidString.lowercased(), directoryHint: .isDirectory))
    }

    private static func excludeFromBackup(_ root: URL) {
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var folder = root
        try? folder.setResourceValues(values)
    }
}

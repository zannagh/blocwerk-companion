import CryptoKit
import Foundation

/// File access inside one package directory.
struct PackageWriter: Sendable {
    let directory: URL

    func url(_ name: String) -> URL {
        directory.appending(path: name)
    }

    func createDirectories(_ names: [String]) throws {
        for name in names {
            try FileManager.default.createDirectory(at: url(name), withIntermediateDirectories: true)
        }
    }

    @discardableResult
    func write(_ data: Data, to name: String) throws -> PackageFile {
        try data.write(to: url(name), options: .atomic)
        return PackageFile(name: name, bytes: data.count, sha256: Self.hex(SHA256.hash(data: data)))
    }

    /// Removes files that ended up not belonging to the package.
    func remove(_ files: [PackageFile]) {
        for file in files {
            try? FileManager.default.removeItem(at: url(file.name))
        }
    }

    /// Size and hash of a file already on disk, read in pieces: videos are large.
    func describe(_ name: String) throws -> PackageFile {
        let handle = try FileHandle(forReadingFrom: url(name))
        defer { try? handle.close() }
        var hasher = SHA256()
        var count = 0
        var more = true
        while more {
            try Task.checkCancellation()
            try autoreleasepool {
                let chunk = try handle.read(upToCount: 1 << 20) ?? Data()
                hasher.update(data: chunk)
                count += chunk.count
                more = !chunk.isEmpty
            }
        }
        return PackageFile(name: name, bytes: count, sha256: Self.hex(hasher.finalize()))
    }

    func size(_ name: String) -> Int64 {
        let values = try? url(name).resourceValues(forKeys: [.fileSizeKey])
        return Int64(values?.fileSize ?? 0)
    }

    private static func hex(_ digest: SHA256.Digest) -> String {
        digest.map { String(format: "%02x", $0) }.joined()
    }
}

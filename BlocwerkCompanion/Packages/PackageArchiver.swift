import Foundation

/// Exports a package directory as one `.bwscan` file: a stored (uncompressed) zip with the
/// manifest first.
enum PackageArchiver {
    static let fileExtension = "bwscan"

    static func archiveURL(for package: URL) -> URL {
        URL.temporaryDirectory.appending(path: package.lastPathComponent + "." + fileExtension)
    }

    /// Writes the archive into the temporary directory, off the main actor.
    @concurrent
    static func archive(_ package: URL) async throws -> URL {
        let target = archiveURL(for: package)
        if FileManager.default.fileExists(atPath: target.path) {
            try FileManager.default.removeItem(at: target)
        }
        let names = try entryNames(in: package)
        try checkSpace(for: names.map { package.appending(path: $0) })
        do {
            let writer = try StoredZipWriter(url: target)
            for name in names {
                try writer.add(file: package.appending(path: name), as: name)
            }
            try writer.close()
        } catch {
            try? FileManager.default.removeItem(at: target)
            throw error
        }
        return target
    }

    /// Removes exports of walls and holds left in the temporary directory, for example when the app ended while
    /// the share sheet was open.
    @concurrent
    static func removeStaleArchives(in folder: URL = .temporaryDirectory) async {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        for file in files where [fileExtension, "zip", "usdz"].contains(file.pathExtension) {
            try? FileManager.default.removeItem(at: file)
        }
    }

    /// The archive is a full copy: the files plus headers have to fit, in the zip's 4 GB, before a
    /// byte is copied.
    static func checkSpace(for files: [URL], free: Int64? = FreeSpace.available(at: .temporaryDirectory)) throws {
        let needed = files.reduce(Int64(0)) { total, file in
            total + Int64((try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        } + Int64(files.count) * 200 + 1_000_000
        guard needed < Int64(UInt32.max) else {
            throw ArchiveError.tooLarge
        }
        if let free, free < needed {
            throw ArchiveError.notEnoughSpace(needed: needed, free: free)
        }
    }

    /// Paths inside the package, manifest first, then sorted.
    static func entryNames(in package: URL) throws -> [String] {
        let root = package.standardizedFileURL.path + "/"
        guard let enumerator = FileManager.default.enumerator(
            at: package, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles])
        else {
            return []
        }
        var names: [String] = []
        while let file = enumerator.nextObject() as? URL {
            guard try file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
                continue
            }
            names.append(String(file.standardizedFileURL.path.dropFirst(root.count)))
        }
        return names.sorted { lhs, rhs in
            (lhs == CaptureManifest.fileName ? 0 : 1, lhs) < (rhs == CaptureManifest.fileName ? 0 : 1, rhs)
        }
    }
}

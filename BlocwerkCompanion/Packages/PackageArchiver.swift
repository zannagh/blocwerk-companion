import Foundation

enum PackageArchiver {
    /// Zips a package directory into the temporary directory, off the main actor.
    @concurrent
    static func zip(_ package: URL) async throws -> URL {
        let target = URL.temporaryDirectory.appending(path: package.lastPathComponent + ".zip")
        var coordinationError: NSError?
        var copyError: (any Error)?
        // Reading a directory "for uploading" makes the system hand out a zip of it.
        NSFileCoordinator().coordinate(
            readingItemAt: package, options: .forUploading, error: &coordinationError
        ) { archive in
            do {
                if FileManager.default.fileExists(atPath: target.path) {
                    try FileManager.default.removeItem(at: target)
                }
                try FileManager.default.copyItem(at: archive, to: target)
            } catch {
                copyError = error
            }
        }
        if let error = coordinationError ?? copyError {
            throw error
        }
        return target
    }
}

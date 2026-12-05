import Foundation

/// A saved scan read for an upload: the manifest's bytes exactly as on disk (the instance stores them as sent and
/// compares them on a resume) and every file it lists.
struct ScanUploadPackage: Sendable {
    var folder: URL
    var scanId: UUID
    var manifest: Data
    var files: [String: ScanUploadFile]

    var totalBytes: Int64 {
        files.values.reduce(0) { $0 + $1.bytes }
    }

    /// Reads `folder/manifest.json`. Refuses an unfinished recording (no files listed) and a listed file that is not
    /// on disk with its size.
    static func read(_ folder: URL) throws -> ScanUploadPackage {
        let manifestURL = folder.appending(path: CaptureManifest.fileName)
        guard let data = try? Data(contentsOf: manifestURL),
              let manifest = try? CaptureManifest.decoder().decode(CaptureManifest.self, from: data)
        else {
            throw ScanUploadError.package("This scan has no readable manifest.")
        }
        guard manifest.isComplete else {
            throw ScanUploadError.package("This recording was never finished, so it cannot be uploaded.")
        }
        var files: [String: ScanUploadFile] = [:]
        for entry in manifest.files + (manifest.rawFiles ?? []) {
            let url = folder.appending(path: entry.name)
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize
            guard size == entry.bytes else {
                throw ScanUploadError.package("\(entry.name) is missing on this iPhone or has changed.")
            }
            files[entry.name] = ScanUploadFile(name: entry.name, bytes: Int64(entry.bytes), sha256: entry.sha256, url: url)
        }
        return ScanUploadPackage(folder: folder, scanId: manifest.scanId, manifest: data, files: files)
    }
}

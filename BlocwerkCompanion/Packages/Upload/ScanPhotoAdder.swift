import CryptoKit
import Foundation

/// Puts panel photos into a saved scan before its upload: copies them to `photos/`, lists them in the manifest's
/// `files` with size and hash, and names each one's panel in `panelPhotos`. Photos added before are replaced, so it can
/// run again with another choice. Only before the upload's first begin: the instance keeps the manifest as it was sent.
///
/// All or nothing: the new photos are written to `photos.new` first; only when every one of them is there are the
/// folders swapped and the manifest written. A failure on the way leaves the scan as it was.
enum ScanPhotoAdder {
    /// The instance takes at most this many photos with a scan.
    static let maxPhotos = 20

    /// Whether `set(photos, in:)` changes anything: photos to add, or photos the manifest still lists.
    static func needsSet(_ photos: [ScanPhotoSource], in folder: URL) -> Bool {
        let manifest = try? read(folder)
        return !photos.isEmpty || manifest?.files.contains { $0.name.hasPrefix("photos/") } == true
            || manifest?.panelPhotos != nil
    }

    /// Answers how many photos the scan holds now.
    @discardableResult
    static func set(_ photos: [ScanPhotoSource], in folder: URL) throws -> Int {
        var manifest = try read(folder)
        guard manifest.isComplete else {
            throw ScanUploadError.package("This recording was never finished, so photos cannot be added.")
        }
        let files = FileManager.default
        let fresh = folder.appending(path: "photos.new", directoryHint: .isDirectory)
        let current = folder.appending(path: "photos", directoryHint: .isDirectory)
        let old = folder.appending(path: "photos.old", directoryHint: .isDirectory)
        try? files.removeItem(at: fresh)
        try? files.removeItem(at: old)
        defer { try? files.removeItem(at: fresh) }
        let (listed, entries) = try copy(photos.prefix(maxPhotos), to: fresh)
        manifest.files.removeAll { $0.name.hasPrefix("photos/") }
        manifest.files += listed
        manifest.panelPhotos = entries.isEmpty ? nil : entries
        let encoded = try CaptureManifest.encoder().encode(manifest)
        if files.fileExists(atPath: current.path(percentEncoded: false)) {
            try files.moveItem(at: current, to: old)
        }
        if !entries.isEmpty {
            try files.moveItem(at: fresh, to: current)
        }
        try encoded.write(to: folder.appending(path: CaptureManifest.fileName), options: .atomic)
        try? files.removeItem(at: old)
        return entries.count
    }

    /// Copies the photos as `p01.jpg` … into `folder`; answers their file entries and panels.
    private static func copy(
        _ photos: ArraySlice<ScanPhotoSource>, to folder: URL
    ) throws -> ([PackageFile], [ManifestPanelPhoto]) {
        var listed: [PackageFile] = []
        var entries: [ManifestPanelPhoto] = []
        var usedCells = Set<PanelCell>()
        for (index, photo) in photos.enumerated() {
            let file = String(format: "p%02d.jpg", index + 1)
            let data = try Data(contentsOf: photo.url)
            if index == 0 {
                // Not intermediate: a scan deleted meanwhile is not made again.
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
            }
            try data.write(to: folder.appending(path: file))
            listed.append(PackageFile(name: "photos/\(file)", bytes: data.count, sha256: hex(SHA256.hash(data: data))))
            // The instance takes one photo per panel; a second one for a panel goes without one.
            let cell = photo.cell.flatMap { usedCells.insert($0).inserted ? $0 : nil }
            entries.append(ManifestPanelPhoto(file: "photos/\(file)", col: cell?.col, row: cell?.row))
        }
        return (listed, entries)
    }

    private static func read(_ folder: URL) throws -> CaptureManifest {
        try CaptureManifest.decoder().decode(CaptureManifest.self, from: Data(contentsOf: folder.appending(path: CaptureManifest.fileName)))
    }

    private static func hex(_ digest: SHA256.Digest) -> String {
        digest.map { String(format: "%02x", $0) }.joined()
    }
}

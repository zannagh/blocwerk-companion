import CryptoKit
import Foundation
import Synchronization

/// Puts panel photos into a saved scan before its upload: copies them to `photos/`, lists them in the manifest's
/// `files` with size and hash, and names each one's panel in `panelPhotos`. Photos added before are replaced, so it can
/// run again with another choice. Only before the upload's first begin: the instance keeps the manifest as it was sent.
///
/// Safe at every step: each choice gets file names of its own (`photos/<round>-p01.jpg`), written next to the photos of
/// the choice before. The atomic write of the manifest is the one moment the choice changes, so before it the old
/// manifest still lists old photos that are there, and after it the new one lists new ones that are there. Photos no
/// manifest lists any more are swept afterwards, and by `repair` at launch if the app ended first.
enum ScanPhotoAdder {
    /// The instance takes at most this many photos with a scan.
    static let maxPhotos = 20

    /// One change or repair at a time: the repair at launch never sweeps the photos a reader's change has just
    /// written and not yet listed.
    private static let busy = Mutex(())

    /// Where `set` stops early, for the tests of an interrupted change.
    enum Stop: Error {
        case afterPhotos
        case afterManifest
    }

    /// The photos the scan holds from an earlier start: listed in its manifest and still there.
    static func listedCount(in folder: URL) -> Int {
        let files = (try? read(folder))?.files ?? []
        return files.count {
            $0.name.hasPrefix("photos/") && FileManager.default.fileExists(atPath: folder.appending(path: $0.name).path(percentEncoded: false))
        }
    }

    /// Answers how many photos the scan holds now.
    @discardableResult
    static func set(
        _ photos: [ScanPhotoSource], in folder: URL, maxBytes: Int = ScanPhotoSizing.maxBytes, stop: Stop? = nil
    ) throws -> Int {
        try busy.withLock { _ in try setLocked(photos, in: folder, maxBytes: maxBytes, stop: stop) }
    }

    private static func setLocked(_ photos: [ScanPhotoSource], in folder: URL, maxBytes: Int, stop: Stop?) throws -> Int {
        var manifest = try read(folder)
        guard manifest.isComplete else {
            throw ScanUploadError.package("This recording was never finished, so photos cannot be added.")
        }
        repairLocked(folder)
        let round = String(UUID().uuidString.lowercased().prefix(6))
        let (listed, entries) = try copy(photos.prefix(maxPhotos), round: round, into: folder, maxBytes: maxBytes)
        if stop == .afterPhotos {
            throw Stop.afterPhotos
        }
        manifest.files.removeAll { $0.name.hasPrefix("photos/") }
        manifest.files += listed
        manifest.panelPhotos = entries.isEmpty ? nil : entries
        try CaptureManifest.encoder().encode(manifest).write(to: folder.appending(path: CaptureManifest.fileName), options: .atomic)
        if stop == .afterManifest {
            throw Stop.afterManifest
        }
        repairLocked(folder)
        return entries.count
    }

    /// Deletes photos the manifest does not list (a change the app did not finish), and the side folders of an older
    /// version of this code. Never touches a listed file.
    static func repair(_ folder: URL) {
        busy.withLock { _ in repairLocked(folder) }
    }

    private static func repairLocked(_ folder: URL) {
        let files = FileManager.default
        for side in ["photos.new", "photos.old"] {
            try? files.removeItem(at: folder.appending(path: side, directoryHint: .isDirectory))
        }
        guard let manifest = try? read(folder) else {
            return
        }
        let listed = Set(manifest.files.map(\.name))
        let photos = folder.appending(path: "photos", directoryHint: .isDirectory)
        let names = (try? files.contentsOfDirectory(atPath: photos.path(percentEncoded: false))) ?? []
        for name in names where !listed.contains("photos/\(name)") {
            try? files.removeItem(at: photos.appending(path: name))
        }
        if listed.allSatisfy({ !$0.hasPrefix("photos/") }) {
            try? files.removeItem(at: photos)
        }
    }

    /// Copies the photos as `<round>-p01.jpg` … into the scan's `photos/`; answers their file entries and panels.
    private static func copy(
        _ photos: ArraySlice<ScanPhotoSource>, round: String, into folder: URL, maxBytes: Int
    ) throws -> ([PackageFile], [ManifestPanelPhoto]) {
        var listed: [PackageFile] = []
        var entries: [ManifestPanelPhoto] = []
        var usedCells = Set<PanelCell>()
        let photosFolder = folder.appending(path: "photos", directoryHint: .isDirectory)
        for (index, photo) in photos.enumerated() {
            let name = String(format: "photos/\(round)-p%02d.jpg", index + 1)
            let data = try ScanPhotoSizing.fit(Data(contentsOf: photo.url), maxBytes: maxBytes)
            if index == 0, !FileManager.default.fileExists(atPath: photosFolder.path(percentEncoded: false)) {
                // Not intermediate: a scan deleted meanwhile is not made again.
                try FileManager.default.createDirectory(at: photosFolder, withIntermediateDirectories: false)
            }
            try data.write(to: folder.appending(path: name), options: .atomic)
            listed.append(PackageFile(name: name, bytes: data.count, sha256: hex(SHA256.hash(data: data))))
            // The instance takes one photo per panel; a second one for a panel goes without one.
            let cell = photo.cell.flatMap { usedCells.insert($0).inserted ? $0 : nil }
            entries.append(ManifestPanelPhoto(file: name, col: cell?.col, row: cell?.row))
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

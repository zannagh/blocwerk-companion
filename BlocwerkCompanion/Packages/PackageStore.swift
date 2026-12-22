import Foundation

/// The capture packages on this iPhone, one directory each under Documents/Scans.
struct PackageStore: Sendable {
    static var defaultRoot: URL {
        URL.documentsDirectory.appending(path: "Scans", directoryHint: .isDirectory)
    }

    var root = PackageStore.defaultRoot
    var sizes = PackageSizeCache.shared
    var owners = ScanOwners.app

    /// `packages()` off the main actor: sizing a capture walks thousands of files.
    @concurrent
    func load() async throws -> [CapturePackage] {
        try packages()
    }

    /// Newest first.
    func packages() throws -> [CapturePackage] {
        guard FileManager.default.fileExists(atPath: root.path) else {
            return []
        }
        let owners = owners.all()
        return try FileManager.default
            .contentsOfDirectory(at: root, includingPropertiesForKeys: [.isDirectoryKey])
            .filter { try $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true }
            .map { url in
                var package = describe(url)
                package.owner = owners[url.lastPathComponent]
                return package
            }
            .sorted { ($0.startedAt ?? .distantPast) > ($1.startedAt ?? .distantPast) }
    }

    /// Keeps the scans out of the iPhone's iCloud backup (a scan is several GB; it lives on the instance once uploaded).
    /// The flag on the folder covers everything in it. Made when missing, so it holds for the first recording too.
    func excludeFromBackup() throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var folder = root
        try folder.setResourceValues(values)
    }

    /// Finishes or undoes a change of panel photos the app did not get to finish (see `ScanPhotoAdder.repair`).
    func repairPhotos() {
        for package in (try? packages()) ?? [] where package.isComplete {
            ScanPhotoAdder.repair(package.url)
        }
    }

    func delete(_ package: CapturePackage) throws {
        try FileManager.default.removeItem(at: package.url)
        sizes.remove(package.url)
        owners.set(nil, for: package.url.lastPathComponent)
    }

    private func describe(_ url: URL) -> CapturePackage {
        let manifestURL = url.appending(path: CaptureManifest.fileName)
        let manifest = (try? Data(contentsOf: manifestURL)).flatMap {
            try? CaptureManifest.decoder().decode(CaptureManifest.self, from: $0)
        }
        // Only a completed package is sure not to change any more.
        let isComplete = manifest?.isComplete ?? false
        let byteCount = isComplete ? sizes.size(of: url) { size(of: url) } : size(of: url)
        return CapturePackage(
            url: url, byteCount: byteCount,
            scanId: manifest?.scanId, startedAt: manifest?.startedAt, frameCount: manifest?.frames.count,
            isComplete: isComplete, recovery: manifest?.recovery)
    }

    private func size(of directory: URL) -> Int64 {
        let keys: Set<URLResourceKey> = [.fileSizeKey, .isRegularFileKey]
        let enumerator = FileManager.default.enumerator(
            at: directory, includingPropertiesForKeys: Array(keys))
        var total: Int64 = 0
        while let file = enumerator?.nextObject() as? URL {
            let values = try? file.resourceValues(forKeys: keys)
            if values?.isRegularFile == true {
                total += Int64(values?.fileSize ?? 0)
            }
        }
        return total
    }
}

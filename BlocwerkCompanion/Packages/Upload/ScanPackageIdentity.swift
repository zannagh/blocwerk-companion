import Foundation

/// Gives a saved scan a new scan id, so it can be uploaded again as a new scan after the instance received it with an
/// earlier manifest. Only the manifest's `scanId` changes; the instance keeps the scan it has.
enum ScanPackageIdentity {
    @discardableResult
    static func renew(_ folder: URL) throws -> UUID {
        let url = folder.appending(path: CaptureManifest.fileName)
        var manifest = try CaptureManifest.decoder().decode(CaptureManifest.self, from: Data(contentsOf: url))
        manifest.scanId = UUID()
        try CaptureManifest.encoder().encode(manifest).write(to: url, options: .atomic)
        return manifest.scanId
    }
}

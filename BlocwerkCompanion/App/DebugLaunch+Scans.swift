import Foundation

/// Saved scans of two people, for headless screenshots: `-bwOpenTool wall-scan -bwScanSample list|sheet|question` opens the
/// saved scans, the sheet of the one that asks whose it is, or the question before another account's scan is deleted.
extension DebugLaunch {
    static var scanSample: String? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwScanSample")
        #else
        nil
        #endif
    }

    /// Writes the scans and their uploads (nothing is sent). Before the upload centre reads its list.
    static func writeScanSamples(instance: URL?) {
        #if DEBUG
        guard scanSample != nil, let instance else {
            return
        }
        let partition = WallCaches.partition(for: instance)
        let own = MarkReader(accountId: Account.sample.id, keyTag: nil)
        let other = MarkReader(accountId: UUID(), keyTag: "other")
        // The stub sign-in has no key, so a scan without any owner would pass for its own.
        let earlier = MarkReader(accountId: nil, keyTag: "earlier")
        let samples: [(name: String, owner: MarkReader, upload: ScanUploadStatus?)] = [
            ("sample-own", own, nil), ("sample-paused", own, .stopped(message: "Paused.")), ("sample-old", earlier, .uploading),
            ("sample-other", other, .uploading), ("sample-elsewhere", own, nil),
        ]
        var records: [ScanUploadRecord] = []
        for (index, sample) in samples.enumerated() {
            guard let scanId = try? writeScan(sample.name, daysAgo: index) else {
                continue
            }
            let isElsewhere = sample.name == "sample-elsewhere"
            let owner = ScanOwner(sample.owner, instance: isElsewhere ? "elsewhere" : partition, host: isElsewhere ? "test.blocwerk.app" : instance.host())
            ScanOwners.app.set(sample.name == "sample-old" ? nil : owner, for: sample.name)
            if let status = sample.upload {
                var record = ScanUploadRecord(
                    scanId: scanId, folderName: sample.name, wallId: UUID(), wallName: "The Attic", instance: partition,
                    instanceHost: instance.host() ?? "", allowsCellular: false, startedAt: .now, status: status)
                record.ownerId = sample.owner.accountId
                record.ownerTag = sample.owner.keyTag
                records.append(record)
            }
        }
        let store = FileScanUploadStore()
        store.save(records + store.load().filter { !$0.folderName.hasPrefix("sample-") })
        #endif
    }

    #if DEBUG
    private static func writeScan(_ name: String, daysAgo: Int) throws -> UUID {
        let folder = PackageStore.defaultRoot.appending(path: name, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var manifest = CaptureManifest(
            scanId: UUID(), startedAt: .now.addingTimeInterval(TimeInterval(-daysAgo) * 86_400),
            device: CaptureDevice(model: "iPhone18,1", osVersion: "26.1", appVersion: "1", appBuild: "1"))
        manifest.files = [PackageFile(name: "video.mov", bytes: 1, sha256: String(repeating: "0", count: 64))]
        try CaptureManifest.encoder().encode(manifest).write(to: folder.appending(path: CaptureManifest.fileName))
        return manifest.scanId
    }
    #endif
}

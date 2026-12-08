import Foundation

extension ScanUploadCenter {
    /// Large files on the background session, small ones on a session of their own, both following the switch. One
    /// foreground session per setting, made once, so runs do not leave sessions behind.
    nonisolated static func liveUploader(api: ScanUploadAPI, allowsCellular: Bool) -> ScanUploader {
        ScanUploader(api: api, large: ScanBackgroundSender.shared, small: allowsCellular ? anyNetwork : wifiOnly)
    }

    private nonisolated static let wifiOnly = ForegroundScanFileSender(allowsCellular: false)
    private nonisolated static let anyNetwork = ForegroundScanFileSender(allowsCellular: true)

    @concurrent
    nonisolated static func preparePhotos(_ photos: [ScanPhotoSource], in folder: URL) async throws {
        if !photos.isEmpty {
            try ScanPhotoAdder.set(photos, in: folder)
        }
    }

    func record(_ scanId: UUID) -> ScanUploadRecord? {
        records.first { $0.scanId == scanId }
    }

    func isRunning(_ scanId: UUID) -> Bool {
        runs[scanId] != nil
    }

    func folder(of record: ScanUploadRecord) -> URL {
        scansRoot.appending(path: record.folderName, directoryHint: .isDirectory)
    }

    func persist() {
        store.save(records)
    }
}

import Foundation
import Testing
@testable import Blocwerk

/// What the saved scans list and the upload sheet say, the scans kept out of the backup, and the scan id on a saved scan.
struct ScanUploadScreenTests {
    private func record(_ status: ScanUploadStatus, cellular: Bool = false) -> ScanUploadRecord {
        ScanUploadRecord(
            scanId: UUID(), folderName: "scan", wallId: UUID(), wallName: "The Attic", instance: "i", instanceHost: "x.test",
            allowsCellular: cellular, startedAt: .now, status: status)
    }

    private func progress(_ phase: ScanUploadPhase) -> ScanUploadProgress {
        ScanUploadProgress(phase: phase, sentBytes: 1_200_000_000, totalBytes: 4_600_000_000, filesLeft: 10)
    }

    @Test func eachStateHasItsLine() {
        #expect(ScanUploadText.line(record: nil, progress: nil, waitingForNetwork: false, isRunning: false) == nil)
        #expect(ScanUploadText.line(record: record(.received(at: .now)), progress: nil, waitingForNetwork: false, isRunning: false)
            == ScanUploadText(text: "Received by the server, waiting for processing", kind: .success))
        #expect(ScanUploadText.line(record: record(.stopped(message: "Paused.")), progress: nil, waitingForNetwork: false, isRunning: false)?.kind == .info)
        #expect(ScanUploadText.line(record: record(.stopped(message: "Refused.")), progress: nil, waitingForNetwork: false, isRunning: false)
            == ScanUploadText(text: "Refused.", kind: .danger))
        #expect(ScanUploadText.line(record: record(.uploading), progress: nil, waitingForNetwork: true, isRunning: true)?.text == "Waiting for Wi-Fi")
        #expect(ScanUploadText.line(record: record(.uploading, cellular: true), progress: nil, waitingForNetwork: true, isRunning: true)?.text == "Waiting for a network")
        #expect(ScanUploadText.line(record: record(.uploading), progress: nil, waitingForNetwork: false, isRunning: false)?.text == "Uploading; goes on when the app is open")
    }

    @Test func aRunningUploadSaysHowFarItIs() {
        let sending = ScanUploadText.line(record: record(.uploading), progress: progress(.sending), waitingForNetwork: false, isRunning: true)
        let waiting = ScanUploadText.line(record: record(.uploading), progress: progress(.waiting(.offline)), waitingForNetwork: false, isRunning: true)

        #expect(sending?.text.hasPrefix("Uploading 26 % · ") == true)
        #expect(sending?.text.contains(" of ") == true)
        #expect(waiting == ScanUploadText(text: ScanUploadError.offline.message, kind: .warning))
    }

    @Test func theScansFolderIsKeptOutOfTheBackupAndMadeWhenMissing() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "Scans-\(UUID().uuidString)", directoryHint: .isDirectory)
        let store = PackageStore(root: root)

        try store.excludeFromBackup()

        #expect(try root.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
    }

    @Test func theLaunchSetupExcludesTheBackupAndRepairsAnUnfinishedPhotoChange() async throws {
        let folder = try ScanUploadKit.package()
        let root = folder.deletingLastPathComponent()
        let photos = folder.appending(path: "photos", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: photos, withIntermediateDirectories: true)
        try Data([1]).write(to: photos.appending(path: "abc123-p01.jpg"))

        await ScanStorageSetup.run(store: PackageStore(root: root))

        #expect(try root.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        #expect(!FileManager.default.fileExists(atPath: photos.path(percentEncoded: false)))
    }

    @Test func aSavedScanKnowsItsScanId() throws {
        let folder = try ScanUploadKit.package()
        let package = try ScanUploadPackage.read(folder)

        let listed = try PackageStore(root: folder.deletingLastPathComponent()).packages().first { $0.url.lastPathComponent == folder.lastPathComponent }

        #expect(listed?.scanId == package.scanId)
    }
}

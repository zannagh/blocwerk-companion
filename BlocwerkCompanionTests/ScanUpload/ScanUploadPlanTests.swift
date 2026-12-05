import Foundation
import Testing
@testable import Blocwerk

/// Reading a saved scan for an upload, splitting what is missing into lanes, and the waits between tries.
struct ScanUploadPlanTests {
    private func state(missing: [String], received: Int64 = 0) -> ScanServerState {
        ScanServerState(
            scanId: UUID(), wallId: ScanUploadKit.wall, status: ScanServerState.uploading, stage: nil, missing: missing,
            totalFiles: 8, totalBytes: 12_000, receivedBytes: received)
    }

    @Test func readsEveryListedFileWithTheManifestBytesAsTheyAre() throws {
        let folder = try ScanUploadKit.package()

        let package = try ScanUploadPackage.read(folder)

        #expect(package.files.count == ScanUploadKit.names.count + 1)
        #expect(package.files["raw/imu-gyro.csv"]?.bytes == 300)
        #expect(package.manifest == (try Data(contentsOf: folder.appending(path: "manifest.json"))))
    }

    @Test func anUnfinishedRecordingIsRefused() throws {
        let folder = try ScanUploadKit.package(complete: false)

        #expect(throws: ScanUploadError.package("This recording was never finished, so it cannot be uploaded.")) {
            _ = try ScanUploadPackage.read(folder)
        }
    }

    @Test func aFileMissingOrChangedOnThisIPhoneIsRefused() throws {
        let folder = try ScanUploadKit.package()
        try Data([1, 2, 3]).write(to: folder.appending(path: "depth/d000001.png"))

        #expect(throws: ScanUploadError.package("depth/d000001.png is missing on this iPhone or has changed.")) {
            _ = try ScanUploadPackage.read(folder)
        }
    }

    @Test func videosAndTheMeshGoInTheLargeLaneLargestFirst() throws {
        let package = try ScanUploadPackage.read(ScanUploadKit.package(large: 4_000, small: 300))

        let plan = try ScanUploadPlan(state: state(missing: ["depth/d000001.png", "mesh/arkit.ply", "video/seg0-000.mov"], received: 500), package: package)

        #expect(Set(plan.large.map(\.name)) == ["mesh/arkit.ply", "video/seg0-000.mov"])
        #expect(plan.small.map(\.name) == ["depth/d000001.png"])
        #expect(plan.bytesLeft == 8_300)
        #expect(plan.receivedBytes == 500)
    }

    @Test func aBigFileOfAnyKindGoesInTheLargeLane() {
        let file = ScanUploadFile(name: "raw/imu-motion.csv", bytes: 9_000_000, sha256: "", url: URL(filePath: "/x"))

        #expect(file.isLarge)
        #expect(!ScanUploadFile(name: "raw/events.jsonl", bytes: 9_000, sha256: "", url: URL(filePath: "/x")).isLarge)
    }

    @Test func aFileTheInstanceAsksForButThePackageLacksStopsThePlan() throws {
        let package = try ScanUploadPackage.read(ScanUploadKit.package())

        #expect(throws: ScanUploadError.package("The instance asks for photos/p01.heic, which this scan does not have.")) {
            _ = try ScanUploadPlan(state: state(missing: ["photos/p01.heic"]), package: package)
        }
    }

    @Test func waitsGrowUpToAMinuteAndOnlyForErrorsThatPass() {
        let policy = ScanRetryPolicy()

        #expect((1...6).map { policy.delay(after: $0, error: .offline) } == [.seconds(2), .seconds(4), .seconds(8), .seconds(16), .seconds(32), .seconds(60)])
        #expect(policy.delay(after: 19, error: .offline) == .seconds(60))
        #expect(policy.delay(after: 20, error: .offline) == nil)
        #expect(policy.delay(after: 1, error: .busy(status: 429, retryAfter: 120)) == .seconds(60))
        #expect(policy.delay(after: 1, error: .signedOut) == nil)
        #expect(policy.delay(after: 1, error: .refused(status: 403, message: "", problems: [])) == nil)
    }

    @Test func answersMapToErrorsThatPassOrStop() {
        #expect(ScanUploadError.answer(status: 503, body: Data(), retryAfter: nil).isRetryable)
        #expect(ScanUploadError.answer(status: 408, body: Data(), retryAfter: nil).isRetryable)
        #expect(ScanUploadError.answer(status: 401, body: Data(), retryAfter: nil) == .signedOut)
        #expect(ScanUploadError.answer(status: 403, body: Data(), retryAfter: nil) == .refused(status: 403, message: "The instance refused the upload (403).", problems: []))
        #expect(!ScanUploadError.answer(status: 422, body: Data(#"{"message":"x"}"#.utf8), retryAfter: nil).isRetryable)
    }

    @Test func networkErrorsAreOfflineCertificateErrorsInsecureOthersPassThrough() {
        #expect(ScanUploadError.transport(URLError(.networkConnectionLost)) as? ScanUploadError == .offline)
        #expect(ScanUploadError.transport(URLError(.timedOut)) as? ScanUploadError == .offline)
        #expect(ScanUploadError.transport(URLError(.serverCertificateHasBadDate)) as? ScanUploadError == .insecure)
        #expect(ScanUploadError.transport(URLError(.secureConnectionFailed)) as? ScanUploadError == .insecure)
        #expect(!ScanUploadError.insecure.isRetryable)
        #expect(ScanUploadError.transport(CredentialStoreError(status: -25300)) as? ScanUploadError == nil)
    }

    @Test func oneCallWaitingDoesNotOutliveItsRetryNorHideAnother() {
        let reports = Recorder<ScanUploadProgress>()
        let tracker = ScanProgressTracker { _ = reports.add($0) }

        tracker.waiting("video/a.mov", .offline)
        tracker.waiting("depth/b.png", .busy(status: 503, retryAfter: nil))
        tracker.recovered("depth/b.png")
        let stillWaiting = reports.all.last?.phase
        tracker.recovered("video/a.mov")

        #expect(stillWaiting == .waiting(.offline))
        #expect(reports.all.last?.phase == .starting)
        #expect(reports.all.map(\.sequence) == [1, 2, 3, 4])
    }

    @Test func onlyTheFirstSignOutCounts() {
        let tracker = ScanProgressTracker { _ in }

        #expect(tracker.claimSignOut())
        #expect(!tracker.claimSignOut())
    }
}

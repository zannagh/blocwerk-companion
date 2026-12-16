import Foundation
import Testing
@testable import Blocwerk

/// Leaving a scan-first wall before its upload starts, and coming back: the wall and the scan recorded for it are kept
/// on the device, New Wall offers them instead of a blank form, and they are forgotten once the upload starts or the
/// reader sets them aside. A process check cut short by leaving is asked again, not shown as a failure.
@MainActor
struct WallScanFirstReturnTests {
    private let wallId = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a20")!
    private let scanId = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a21")!
    private let owner = ScanFirstOwner(instance: URL(string: "https://blocwerk.invalid")!, account: UUID())
    private let opened = Date(timeIntervalSince1970: 1_800_000_000)
    private let memory = ScanFirstMemory.isolated()

    private var pending: ScanFirstPending {
        ScanFirstPending(wallId: wallId, wallName: "Garage", owner: owner)
    }

    private func package(_ name: String, id: UUID?, at offset: TimeInterval) -> CapturePackage {
        CapturePackage(
            url: URL(filePath: "/tmp/Scans/\(name)"), byteCount: 1, scanId: id, startedAt: opened.addingTimeInterval(offset),
            frameCount: 1, isComplete: true)
    }

    private func record(_ status: ScanUploadStatus) -> ScanUploadRecord {
        ScanUploadRecord(
            scanId: scanId, folderName: "new", wallId: wallId, wallName: "Garage", instance: "i", instanceHost: "h",
            allowsCellular: false, startedAt: opened, status: status)
    }

    private func createScanFirst() async -> WallCreateModel {
        let created = Data(#"{"wallId":"\#(wallId.uuidString.lowercased())","name":"Garage","description":null,"angle":30}"#.utf8)
        let (session, base) = StubURLProtocol.session { _ in (200, created) }
        let admin = HTTPWallAdminService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_a"), session: session))
        let model = WallCreateModel(memory: memory)
        model.owner = owner
        model.form = WallCreateForm(name: "Garage", angle: 30)
        model.start = .scan
        await model.submit(admin)
        return model
    }

    @Test func aPhotoWallCanStillBeMadeWithoutAPhotoAndIsNotRemembered() async {
        let created = Data(#"{"wallId":"\#(wallId.uuidString.lowercased())","name":"Garage","description":null,"angle":30}"#.utf8)
        let (session, base) = StubURLProtocol.session { _ in (200, created) }
        let admin = HTTPWallAdminService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_a"), session: session))
        let model = WallCreateModel(memory: memory)
        model.owner = owner
        model.form = WallCreateForm(name: "Garage", angle: 30)
        #expect(model.canSubmit, "Create Wall without a photo, as before")
        await model.submit(admin)
        #expect(model.phase == .created(wallId, photoProblem: nil) && model.scanFirst == nil)
        #expect(memory.load(for: owner).isEmpty)
    }

    @Test func aScanFirstWallIsRememberedAndNewWallOffersItAgain() async {
        let first = await createScanFirst()
        #expect(first.scanFirst == pending && memory.load(for: owner) == [pending])

        // Left and opened again: New Wall offers the waiting wall instead of the blank form.
        let again = WallCreateModel(memory: memory)
        again.owner = owner
        await again.lookForPendingScan(.none)
        #expect(again.pendingScan == pending && again.scanFirst == nil)
        again.continuePendingScan()
        #expect(again.scanFirst == pending && again.pendingScan == nil)

        // Another instance never sees it.
        let elsewhere = WallCreateModel(memory: memory)
        elsewhere.owner = ScanFirstOwner(instance: URL(string: "https://other.invalid")!, account: owner.account)
        await elsewhere.lookForPendingScan(.none)
        #expect(elsewhere.pendingScan == nil)
    }

    @Test func makingANewWallInsteadForgetsTheWaitingOne() async {
        _ = await createScanFirst()
        let again = WallCreateModel(memory: memory)
        again.owner = owner
        await again.lookForPendingScan(.none)
        await again.setPendingScanAside(.none)
        #expect(again.pendingScan == nil && memory.load(for: owner).isEmpty)
    }

    @Test func theRecordedScanIsFoundAgainAfterLeaving() {
        let model = WallScanFirstModel(pending: pending, memory: memory)
        model.recordingOpened(at: opened)
        #expect(memory.pending(wallId, for: owner)?.recordingSince == opened)
        model.recordingClosed([package("new", id: scanId, at: 10)])

        // Back on the page: a new model from what was kept picks the same scan, before its upload.
        let packages = [package("old", id: UUID(), at: -60), package("new", id: scanId, at: 10)]
        let returned = WallScanFirstModel(pending: memory.pending(wallId, for: owner)!, memory: memory)
        returned.resume(packages)
        #expect(returned.package?.scanId == scanId && returned.notice == nil)
        #expect(returned.step(record: nil) == .upload(package("new", id: scanId, at: 10)))
    }

    @Test func aReturnBeforeAnyRecordingStaysOnScan() {
        memory.save(pending)
        let returned = WallScanFirstModel(pending: memory.pending(wallId, for: owner)!, memory: memory)
        returned.resume([package("old", id: UUID(), at: -60)])
        #expect(returned.step(record: nil) == .scan && returned.notice == nil)
    }

    @Test func theWallIsForgottenOnceItsUploadStarts() {
        let model = WallScanFirstModel(pending: pending, memory: memory)
        model.recordingOpened(at: opened)
        model.recordingClosed([package("new", id: scanId, at: 10)])
        model.stepShown(model.step(record: nil))
        #expect(!memory.load(for: owner).isEmpty, "still waiting before the upload")
        model.stepShown(model.step(record: record(.uploading)))
        #expect(memory.load(for: owner).isEmpty)
    }

    @Test func takingAPhotoInsteadForgetsTheWall() {
        memory.save(pending)
        WallScanFirstModel(pending: pending, memory: memory).abandon()
        #expect(memory.load(for: owner).isEmpty)
    }

    @Test func aNewerScanFirstWallIsNotForgottenByTheOlderOne() {
        memory.save(pending)
        let newer = ScanFirstPending(wallId: UUID(), wallName: "Shed", owner: owner)
        memory.save(newer)
        memory.clear(wallId)
        #expect(memory.load(for: owner) == [newer])
    }

    @Test func aCheckCutShortByLeavingIsAskedAgainNotFailed() async {
        let model = WallScanFirstModel(pending: pending, memory: memory)
        model.recordingOpened(at: opened)
        model.recordingClosed([package("new", id: scanId, at: 10)])
        let check = Task {
            await model.checkProcessing { _, _ in
                try await Task.sleep(for: .seconds(30))
                throw CancellationError()
            }
        }
        while model.outcome != .checking {
            await Task.yield()
        }
        check.cancel()
        await check.value
        #expect(model.outcome == nil && model.step(record: record(.received(at: opened))) == .checking)

        // Shown again: asked once more.
        let ready = ScanProcessInfo(scanId: scanId, photos: [], hasActiveModel: false, openUpdate: false, blocked: nil, jobId: nil)
        await model.checkProcessing { _, _ in ready }
        #expect(model.outcome == .ready(scanId))
    }
}

import Foundation
import Testing
@testable import Blocwerk

/// A scan-made model waiting for the reader's check is remembered with the wall (for its instance and account only), so
/// coming back to the wall's page shows the confirmation again until the model is checked, discarded or set aside.
@MainActor
struct ScanProposalReturnTests {
    private let wallId = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a30")!
    private let scanId = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a31")!
    private let owner = ScanFirstOwner(instance: URL(string: "https://blocwerk.invalid")!, account: UUID())
    private let opened = Date(timeIntervalSince1970: 1_800_000_000)
    private let memory = ScanFirstMemory.isolated()

    private var pending: ScanFirstPending {
        ScanFirstPending(wallId: wallId, wallName: "Garage", owner: owner, recordingSince: opened)
    }

    private var scan: CapturePackage {
        CapturePackage(
            url: URL(filePath: "/tmp/Scans/a"), byteCount: 1, scanId: scanId, startedAt: opened.addingTimeInterval(5),
            frameCount: 1, isComplete: true)
    }

    /// A wall whose scan was recorded and whose processing started.
    private func processing() -> WallScanFirstModel {
        let model = WallScanFirstModel(pending: pending, memory: memory)
        model.resume([scan])
        model.processingStarted()
        model.stepShown(model.step(record: nil))
        return model
    }

    @Test func startingProcessingRemembersTheWallWithItsScanForItsOwnerOnly() {
        let model = processing()

        #expect(model.step(record: nil) == .started)
        let entry = memory.pending(wallId, for: owner)
        #expect(entry?.proposalScanId == scanId && entry?.recordingSince == nil)
        #expect(memory.pending(wallId, for: ScanFirstOwner(instance: owner.instance, account: UUID())) == nil)
        #expect(memory.pending(wallId, for: ScanFirstOwner(instance: URL(string: "https://other.invalid")!, account: owner.account)) == nil)
    }

    @Test func comingBackShowsTheConfirmationAgainWithoutTheRecordedScan() throws {
        _ = processing()
        let entry = try #require(memory.pending(wallId, for: owner))
        let back = WallScanFirstModel(pending: entry, memory: memory)
        back.resume([])

        #expect(back.step(record: nil) == .started)
        #expect(back.proposalScanId == scanId)
        back.stepShown(back.step(record: nil))
        #expect(memory.pending(wallId, for: owner) != nil, "showing the confirmation keeps the wall remembered")
    }

    @Test func scanAgainOrSettingTheWallAsideForgetsTheWaitingModel() throws {
        let model = processing()
        model.scanAgain()
        #expect(model.step(record: nil) == .scan && model.proposalScanId == nil)
        let entry = try #require(memory.pending(wallId, for: owner))
        #expect(entry.proposalScanId == nil && entry.recordingSince == nil)

        let again = processing()
        again.abandon()
        #expect(memory.pending(wallId, for: owner) == nil)
    }

    @Test func processingWithoutAScanRemembersNothing() {
        let model = WallScanFirstModel(pending: pending, memory: memory)
        model.processingStarted()

        #expect(model.step(record: nil) == .scan && memory.pending(wallId, for: owner) == nil)
    }

    @Test func aWallRememberedBeforeThisChangeStillLoads() throws {
        let old = Data(
            #"[{"wallId":"\#(wallId.uuidString)","wallName":"Garage","owner":{"instance":"https:\/\/blocwerk.invalid","account":"\#(owner.account.uuidString)"}}]"#
                .utf8)
        let defaults = UserDefaults(suiteName: "scanFirst-\(UUID().uuidString)")!
        defaults.set(old, forKey: ScanFirstMemory.key)

        #expect(ScanFirstMemory(defaults: defaults).pending(wallId, for: owner)?.proposalScanId == nil)
    }
}

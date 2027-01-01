@testable import Blocwerk
import Foundation
import Testing

/// What Apple's computation is asked for. It cannot run in the simulator, so the rules an iPhone ends the app for are
/// checked here.
struct HoldScanConfigurationTests {
    private let folder = HoldScanFolder(url: .temporaryDirectory.appending(path: "HoldScanConfigurationTests"))

    /// iOS ends the app for a checkpoint with pictures handed over one by one; a Mac takes it.
    @Test func theAppsOwnPicturesGoInWithoutACheckpoint() {
        #expect(reconstruction(.wallGuide).configuration.checkpointDirectory == nil)
    }

    @Test(arguments: [HoldScanWay.looseObject, .wallArea])
    func applesPicturesKeepTheirCheckpoint(_ way: HoldScanWay) {
        #expect(reconstruction(way).configuration.checkpointDirectory == folder.checkpoint)
    }

    private func reconstruction(_ way: HoldScanWay) -> HoldReconstruction {
        let record = HoldScanRecord(
            id: UUID(), name: "Hold 1", way: way, createdAt: .now, device: "iPhone17,1", system: "27.3")
        return HoldReconstruction(
            folder: folder, record: record, uncut: folder.uncut, model: folder.model, checkpoint: folder.checkpoint)
    }
}

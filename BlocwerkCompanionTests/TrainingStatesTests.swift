import Foundation
import Testing
@testable import Blocwerk

/// What the list and the versions say became of a training photo.
struct TrainingStatesTests {
    private func item(_ extra: String) throws -> TrainingItem {
        try DocumentDecoder.decode(TrainingItem.self, from: Data("""
            {"id":"\(UUID().uuidString)","title":"Wall","state":"Confirmed","detection":"Done",
             "createdAt":"2026-12-01T00:00:00Z","storedBytes":1\(extra)}
            """.utf8))
    }

    @Test func theStageAndWhatItLeavesOut() throws {
        let kept = try item(#","stage":"NotUsed","note":"NewerNotTaken","reason":"Blurred""#)
        #expect(kept.stageText == "Not used")
        #expect(kept.noteText == "The newer version was not taken; the earlier one stays.")
        #expect(kept.reasonText?.hasPrefix("The photo is blurred.") == true)
        #expect(try item(#","stage":"Waiting","note":null,"reason":null"#).stageText == "Waiting for an administrator")
    }

    @Test func anOlderInstanceOrANewKeyShowsTheState() throws {
        let older = try item("")
        #expect(older.stageText == "Confirmed" && older.noteText == nil && older.reasonText == nil)
        let newer = try item(#","stage":"Later","note":"Later","reason":"Later""#)
        #expect(newer.stageText == "Confirmed" && newer.noteText == nil && newer.reasonText == nil)
    }

    private func version(_ number: Int, approved: Bool = false, rejected: Bool = false, withdrawn: Bool = false) -> TrainingVersion {
        TrainingVersion(
            id: UUID(), version: number, confirmedAt: .now, approved: approved, rejected: rejected, withdrawn: withdrawn,
            reason: "PersonVisible")
    }

    @Test func aVersionSaysWhyNotAndWhenANewerOneReplacedIt() {
        let all = [version(2), version(1)]
        #expect(all[0].status(among: all) == "waiting for an administrator")
        #expect(all[1].status(among: all) == "replaced by a newer version")
        #expect(version(1).status(among: [version(2, withdrawn: true)]) == "waiting for an administrator")
        #expect(version(1, approved: true).status(among: all) == "approved for training")
        #expect(version(1, rejected: true).reasonText == "A person can still be seen in the photo.")
        #expect(version(1, approved: true).reasonText == nil)
    }
}

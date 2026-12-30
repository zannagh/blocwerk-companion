import Foundation
import Testing
@testable import Blocwerk

/// Which wall an upload from "Scan again" starts with, and when the Tools tab asks the instance about the account.
@MainActor
struct SmallGapTests {
    private let walls = [SmallGapTests.wall("Cellar"), SmallGapTests.wall("Attic")]

    private static func wall(_ name: String) -> WallSummary {
        WallSummary(id: UUID(), name: name, photoSha: nil, boulderCount: nil)
    }

    private let tapped = Date(timeIntervalSince1970: 1_000)

    private func chosen(_ current: UUID?, again wallId: UUID?, started: Date?) -> UUID? {
        ScanUploadWall.chosen(
            current, scanningAgain: wallId.map { ScanAgain(wallId: $0, since: tapped) }, scanStartedAt: started, in: walls)
    }

    @Test func theWallScannedAgainIsChosen() {
        #expect(chosen(nil, again: walls[1].id, started: tapped.addingTimeInterval(60)) == walls[1].id)
    }

    @Test func whatIsChosenAlreadyStays() {
        #expect(chosen(walls[0].id, again: walls[1].id, started: tapped.addingTimeInterval(60)) == walls[0].id)
    }

    @Test func nothingIsChosenForAnOlderScanElsewhereOrAWallThatIsNotListed() {
        #expect(chosen(nil, again: walls[1].id, started: tapped.addingTimeInterval(-60)) == nil)
        #expect(chosen(nil, again: walls[1].id, started: nil) == nil)
        #expect(chosen(nil, again: nil, started: tapped) == nil)
        #expect(chosen(nil, again: UUID(), started: tapped) == nil)
    }

    @Test func theEditorOpensAPhotoThatIsThere() {
        let ids = [UUID(), UUID()]
        let panels = ids.map { WallPanel(id: $0, col: 0, row: 0, sha: nil, isOutdated: false) }
        let open = { (shown: UUID?, start: UUID?, reopens: Bool) in
            HoldPanelChoice.toOpen(in: panels, shown: shown, start: start, reopens: reopens)?.id
        }
        #expect(open(nil, ids[1], false) == ids[1])
        #expect(open(nil, nil, false) == ids[0])
        #expect(open(ids[1], nil, false) == nil)
        #expect(open(ids[1], nil, true) == ids[1])
        // Gone from the wall that was read: the first one, not a page that loads for good.
        #expect(open(UUID(), nil, false) == ids[0])
        #expect(open(UUID(), nil, true) == ids[0])
    }

    @Test func toolsAsksOnlyWithTheActiveInstancesOwnKey() {
        let one = URL(string: "https://one.example")!, other = URL(string: "https://other.example")!
        #expect(ToolsView.instanceToAsk(isSignedIn: true, keyReadFor: one, active: one) == one)
        #expect(ToolsView.instanceToAsk(isSignedIn: true, keyReadFor: one, active: other) == nil)
        #expect(ToolsView.instanceToAsk(isSignedIn: true, keyReadFor: nil, active: one) == nil)
        #expect(ToolsView.instanceToAsk(isSignedIn: false, keyReadFor: one, active: one) == nil)
    }

    @Test(arguments: [(320.0, true), (349.0, true), (350.0, false), (393.0, false)])
    func theHoldEditorsBarIsNarrowBelow350(width: Double, narrow: Bool) {
        #expect(HoldEditorTopBar.isNarrow(width: width) == narrow)
    }
}

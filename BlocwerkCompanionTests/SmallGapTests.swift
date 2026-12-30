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

    @Test func theWallScannedAgainIsChosen() {
        #expect(ScanUploadWall.chosen(nil, scanningAgain: walls[1].id, in: walls) == walls[1].id)
    }

    @Test func whatIsChosenAlreadyStays() {
        #expect(ScanUploadWall.chosen(walls[0].id, scanningAgain: walls[1].id, in: walls) == walls[0].id)
    }

    @Test func nothingIsChosenFromElsewhereOrForAWallThatIsNotListed() {
        #expect(ScanUploadWall.chosen(nil, scanningAgain: nil, in: walls) == nil)
        #expect(ScanUploadWall.chosen(nil, scanningAgain: UUID(), in: walls) == nil)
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

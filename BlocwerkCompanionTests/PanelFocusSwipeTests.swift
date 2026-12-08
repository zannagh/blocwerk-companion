import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

struct PanelFocusSwipeTests {
    @Test func aSwipeLeftShowsThePanelToTheRight() {
        let step = PanelSwipe.step(
            translation: CGSize(width: -80, height: 10), predicted: CGSize(width: -90, height: 10), allowsVertical: false, startX: 200)
        #expect(step?.dCol == 1 && step?.dRow == 0)
        let back = PanelSwipe.step(
            translation: CGSize(width: 75, height: 0), predicted: CGSize(width: 75, height: 0), allowsVertical: false, startX: 200)
        #expect(back?.dCol == -1)
    }

    @Test func aShortDragOrASlantedOneIsNoSwipe() {
        #expect(PanelSwipe.step(translation: CGSize(width: -40, height: 0), predicted: CGSize(width: -60, height: 0), allowsVertical: false, startX: 200) == nil)
        #expect(PanelSwipe.step(translation: CGSize(width: -90, height: -60), predicted: CGSize(width: -90, height: -60), allowsVertical: false, startX: 200) == nil)
    }

    @Test func aFlickCountsFromFiftyFivePoints() {
        let flick = PanelSwipe.step(
            translation: CGSize(width: -58, height: 0), predicted: CGSize(width: -200, height: 0), allowsVertical: false, startX: 200)
        #expect(flick?.dCol == 1)
    }

    @Test func upAndDownOnlyInFullScreen() {
        let drag = CGSize(width: 0, height: -90)
        #expect(PanelSwipe.step(translation: drag, predicted: drag, allowsVertical: false, startX: 200) == nil)
        let step = PanelSwipe.step(translation: drag, predicted: drag, allowsVertical: true, startX: 200)
        #expect(step?.dCol == 0 && step?.dRow == 1)
    }

    @Test func aDragFromTheLeftEdgeIsTheSwipeBacks() {
        let drag = CGSize(width: -90, height: 0)
        #expect(PanelSwipe.step(translation: drag, predicted: drag, allowsVertical: false, startX: 18) == nil)
        #expect(PanelSwipe.step(translation: drag, predicted: drag, allowsVertical: false, startX: 20)?.dCol == 1)
        // The right edge has no swipe of its own any more.
        #expect(PanelSwipe.step(translation: drag, predicted: drag, allowsVertical: false, startX: 395)?.dCol == 1)
    }

    @Test func theAwaitingUpdateNoteNeedsAnOutdatedPanelOfTheBoulder() {
        let stale = WallDocumentPanel(id: UUID(), col: 0, row: 0, generation: 1, sha: "a", type: "image/jpeg")
        let fresh = WallDocumentPanel(id: UUID(), col: 1, row: 0, generation: 2, sha: "b", type: "image/jpeg")
        let wall = WallDocument(
            v: 1, wallId: UUID(), name: "W", description: nil, angle: 0, generation: 2, photoSha: nil, panels: [stale, fresh])
        let grid = WallPanelGrid(wall: wall, holds: nil)
        #expect(BoulderOutdatedNote.shows(grid: grid, panels: [stale.id]))
        #expect(!BoulderOutdatedNote.shows(grid: grid, panels: [fresh.id]))

        let single = WallDocument(
            v: 1, wallId: UUID(), name: "W", description: nil, angle: 0, generation: 2, photoSha: nil, panels: [stale])
        #expect(!BoulderOutdatedNote.shows(grid: WallPanelGrid(wall: single, holds: nil), panels: [stale.id]))
    }

    @Test func keptHoldsShowOnlyWhenAskedForEvenWithShowAllHoldsOff() {
        #expect(!HoldOverlay.draws(hold(kept: true), every: true, kept: false))
        #expect(HoldOverlay.draws(hold(kept: true), every: false, kept: true))
        #expect(HoldOverlay.draws(hold(kept: false), every: true, kept: false))
        #expect(!HoldOverlay.draws(hold(kept: false), every: false, kept: true))
    }

    private func hold(kept: Bool) -> HoldsDocumentHold {
        HoldsDocumentHold(
            id: UUID(), panelId: nil, generation: 0, x: 0.5, y: 0.5, radius: 0.1, color: nil, category: "Hand",
            handType: nil, onKickboard: false, isVirtual: false, kept: kept, stackedOn: nil, shape: nil,
            control: nil, holes: nil)
    }
}

import Foundation
import Testing
@testable import Blocwerk

struct PanelPhotoPlanTests {
    private typealias Support = PanelPhotoSupport

    private func plan(_ wall: WallDocument, _ change: (inout PanelPhotoDraft) -> Void = { _ in }) -> PanelPhotoPlan {
        var draft = PanelPhotoDraft(wallId: wall.wallId)
        change(&draft)
        return PanelPhotoPlan(wall: wall, draft: draft)
    }

    private let three = Support.wall([(2, 0, "c"), (0, 0, "a"), (1, 0, "b")])

    @Test(arguments: [
        (0, 0, "Centre panel"), (-1, 0, "Left panel"), (2, 0, "Panel 2 to the right"), (0, -1, "Panel above"),
        (0, 3, "Panel 3 below"), (-1, 1, "Panel below left"), (2, -1, "Panel 1 above, 2 right"),
    ])
    func namesAreTheServers(col: Int, row: Int, name: String) {
        #expect(PanelCell(col: col, row: row).name == name)
    }

    @Test func stepsTowardTheCentreLikeTheServer() {
        #expect(PanelCell(col: 2, row: -1).towardCentre == PanelCell(col: 1, row: -1))
        #expect(PanelCell(col: 0, row: -1).towardCentre == .centre)
        #expect(PanelCell.centre.towardCentre == nil)
    }

    @Test func goesFromTheCentreOutwardAndPassesKeptPanels() {
        #expect(plan(three).open == [.centre, Support.right, Support.far])
        let kept = plan(three) {
            $0.answers = [Support.answer(.centre, sha: "a")]
            $0.kept = [Support.right]
        }
        #expect(kept.open == [Support.far])
    }

    @Test func emptyPlacesAreNextToThePanelsAndReachTheCentre() {
        let empty = plan(three).emptyPlaces.map(\.cell)
        #expect(empty.contains(PanelCell(col: -1, row: 0)) && empty.contains(PanelCell(col: 3, row: 0)))
        // (1, 1) would need (0, 1) first.
        #expect(!empty.contains(PanelCell(col: 1, row: 1)) && !empty.contains(Support.right))
    }

    @Test func aWallWithoutPhotosStartsAtTheCentre() {
        let blank = plan(Support.wall([]))
        #expect(blank.open == [.centre] && blank.livePlaces.isEmpty)
        #expect(PanelGuesser.guess(plan: blank, distances: [:])?.cell == .centre)
        let first = plan(Support.wall([])) { $0.answers = [Support.answer(.centre, sha: nil)] }
        #expect(first.emptyPlaces.contains { $0.cell == Support.right } && first.listed.map(\.cell) == [.centre])
        #expect(first.blockers.contains { $0.contains("no photo yet") })
    }

    @Test func aSinglePhotoIsTheCentre() {
        let single = plan(Support.wall([], photoSha: Support.sha("e")))
        #expect(single.livePlaces == [PanelPlace(cell: .centre, sha: Support.sha("e"), isLive: true)])
    }

    @Test func blocksWhatTheInstanceWouldRefuse() {
        #expect(plan(three).blockers == ["Add a photo of at least one panel."])
        let outer = plan(three) { $0.answers = [Support.answer(Support.right, sha: "b")] }
        #expect(outer.blockers == ["Right panel also needs a new photo of the centre panel."])
        let waiting = plan(three) {
            $0.answers = [Support.answer(.centre, sha: "a")]
            $0.waiting = ["x.jpg"]
        }
        #expect(waiting.blockers == ["Say which panel each photo is for."])
        let fresh = plan(three) {
            $0.answers = [Support.answer(.centre, sha: "a"), Support.answer(PanelCell(col: -1, row: 0), sha: nil)]
        }
        #expect(fresh.blockers.count == 1 && fresh.blockers[0].contains("Left panel is new"))
        #expect(plan(three) { $0.answers = [Support.answer(.centre, sha: "a")] }.blockers.isEmpty)
    }

    @Test func anAnswerForAnOlderPhotoMustBeCheckedAgain() {
        let changed = plan(three) { $0.answers = [Support.answer(.centre, sha: "f")] }
        #expect(changed.isOutdated(.centre) && changed.blockers[0].contains("Check this panel again"))
        // A panel that appeared where the reader answered "new panel".
        #expect(plan(three) { $0.answers = [Support.answer(.centre, sha: nil)] }.isOutdated(.centre))
    }

    @Test func theGuessFollowsTheOrderUnlessOnePhotoIsClearlyAhead() {
        let all = plan(three)
        let close: [PanelCell: Double] = [.centre: 0.5, Support.right: 0.45, Support.far: 0.9]
        #expect(PanelGuesser.guess(plan: all, distances: close) == PanelGuess(cell: .centre, reason: .order))
        let clear: [PanelCell: Double] = [.centre: 0.5, Support.right: 0.3, Support.far: 0.9]
        #expect(PanelGuesser.guess(plan: all, distances: clear) == PanelGuess(cell: Support.right, reason: .looks))
        // An old photo is missing: it could be the right one.
        let missing: [PanelCell: Double] = [.centre: 0.5, Support.right: 0.3]
        #expect(PanelGuesser.guess(plan: all, distances: missing)?.reason == .order)
    }

    @Test func aRepeatedPanelIsNotPreselectedAndTheGuessEndsWhenAllHaveOne() {
        let distances: [PanelCell: Double] = [.centre: 0.1, Support.right: 0.5, Support.far: 0.9]
        let one = plan(three) { $0.answers = [Support.answer(.centre, sha: "a")] }
        // A second photo of the centre: named, but the reader must choose.
        let again = PanelGuesser.guess(plan: one, distances: distances)
        #expect(again == PanelGuess(cell: .centre, reason: .repeated) && again?.preselected == nil)
        #expect(PanelGuesser.guess(plan: one, distances: [:]) == PanelGuess(cell: Support.right, reason: .order))
        let full = plan(three) { draft in
            draft.answers = [(PanelCell.centre, "a"), (Support.right, "b"), (Support.far, "c")].map { Support.answer($0, sha: $1) }
        }
        #expect(PanelGuesser.guess(plan: full, distances: [:]) == nil)
    }
}

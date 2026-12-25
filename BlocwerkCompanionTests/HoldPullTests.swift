import CoreGraphics
import Foundation
import Testing
import UIKit
@testable import Blocwerk

/// The pull direction and squeeze axis: what is sent, how a drag gives them, and what ends the question.
@MainActor
struct HoldPullTests {
    private typealias Panel = HoldDirectionPanel
    private let id = HoldDirectionPanel.first
    private let down = DocumentPoint(dx: 0, dy: 0.1)
    private let across = DocumentPoint(dx: 0.1, dy: 0)

    private func update(_ panel: Panel) throws -> [String: Any] {
        let body = try #require(try JSONSerialization.jsonObject(with: Data(Panel.body(panel.model.batch).utf8)) as? [String: Any])
        return try #require((body["updated"] as? [[String: Any]])?.first)
    }

    private func picked(_ holds: [PanelHold] = [HoldDirectionPanel.hold()]) async -> Panel {
        let panel = await Panel.open(holds)
        panel.session.tap(holds[0].id, at: .zero)
        return panel
    }

    private func close(_ value: DocumentPoint?, _ dx: Double, _ dy: Double) -> Bool {
        value.map { abs($0.dx - dx) < 1e-9 && abs($0.dy - dy) < 1e-9 } ?? false
    }

    @Test(arguments: [3, nil] as [Int?])
    func onlyAChangedDirectionIsSent(revision: Int?) async throws {
        let panel = await picked([Panel.hold(pull: down, revision: revision)]), model = panel.model
        model.change(id) { $0.name = "Jug" }
        var sent = try update(panel)
        #expect(sent["pull"] == nil && sent["squeeze"] == nil, "untouched")
        model.change(id) { $0.squeeze = across }
        sent = try update(panel)
        #expect((sent["squeeze"] as? [String: Double]) == ["dx": 0.1, "dy": 0] && sent["pull"] == nil, "set")
        model.change(id) { $0.pull = across }
        sent = try update(panel)
        #expect((sent["pull"] as? [String: Double]) == ["dx": 0.1, "dy": 0], "changed")
        model.change(id) { $0.pull = nil }
        sent = try update(panel)
        #expect(sent["pull"] is NSNull, "cleared")
    }

    @Test func aDirectionAloneIsAChange() async {
        let panel = await picked()
        panel.model.change(id) { $0.pull = down }
        #expect(panel.model.batch.updated.count == 1 && panel.model.hasChanges)
    }

    @Test func theKeyOfThePocketsSaysWhetherTheInstanceTakesThem() async throws {
        for (holes, says) in [("", false), (", \"shapeHoles\": null", true), (", \"shapeHoles\": [[{\"dx\": 0, \"dy\": 0.01}]]", true)] {
            let json = """
            { "id": "\(id.uuidString)", "x": 0.4, "y": 0.5, "radius": 0.03, "shapePoints": null, "color": null,
              "hasProposedColor": false, "category": "Hand", "material": null, "handType": null, "isOnKickboard": false,
              "needsReview": true, "isVirtual": false\(holes) }
            """
            let hold = try DocumentDecoder.decode(PanelHold.self, from: Data(json.utf8))
            #expect(hold.$shapeHoles == says && (hold.shapeHoles != nil) == holes.contains("["), "\(holes)")
            let takes = await Panel.open([hold]).model.takesDirections
            #expect(takes == says, "\(holes)")
        }
        let empty = await Panel.open([]).model.takesDirections
        #expect(!empty)
    }

    @Test func eachSideOfAConflictKeepsItsOwnDirection() {
        let base = EditedHold(Panel.hold())
        var mine = base, theirs = base
        mine.pull = down
        theirs.squeeze = across
        var merged = mine.replayed(from: base, onto: theirs)
        #expect(merged.hold.pull == down && merged.hold.squeeze == across && !merged.clashed)
        theirs.pull = across
        merged = mine.replayed(from: base, onto: theirs)
        #expect(merged.hold.pull == across && merged.clashed)
    }

    /// The photo is twice as high as wide: a tenth across is 40 points, a twentieth down is 40 as well.
    @Test func aDragGivesTheDirectionSeenFromTheCentre() async {
        let panel = await picked(), session = panel.session
        session.startDirectionPick(.pull)
        #expect(session.beginDrag(at: CGPoint(x: 0.9, y: 0.9), onPicked: false))
        session.drag(to: CGPoint(x: 0.6, y: 0.55))
        #expect(close(panel.model.selected?.pull, 0.1, 0.05))
        session.endDrag()
        #expect(session.pickingDirection == nil && panel.model.selected?.x == 0.5)
        session.undo()
        #expect(!panel.model.hasChanges && !panel.model.history.canUndo, "one step")
    }

    /// The radius is 0.05: a pull is 0.06 to 0.175 long, a squeeze 0.1, and 12 points are 0.03 across.
    @Test func theLengthsAreTheWebs() {
        let hold = EditedHold(Panel.hold())
        let photo = CGSize(width: 400, height: 800), start = CGPoint(x: 0.4, y: 0.5)
        let pull = HoldDirectionDrag(direction: .pull, hold: hold, start: start)
        #expect(close(pull.value(at: CGPoint(x: 0.53, y: 0.5), on: photo), 0.06, 0))
        #expect(close(pull.value(at: CGPoint(x: 0.9, y: 0.5), on: photo), 0.175, 0))
        #expect(pull.value(at: CGPoint(x: 0.529, y: 0.5), on: photo) == nil)
        let squeeze = HoldDirectionDrag(direction: .squeeze, hold: hold, start: start)
        #expect(close(squeeze.value(at: CGPoint(x: 0.7, y: 0.5), on: photo), 0.1, 0))
        #expect(squeeze.value(at: CGPoint(x: 0.429, y: 0.5), on: photo) == nil)
    }

    @Test func tooCloseSetsNothingAndTheQuestionStays() async {
        let panel = await picked(), session = panel.session
        session.startDirectionPick(.pull)
        _ = session.beginDrag(at: .zero, onPicked: false)
        session.drag(to: CGPoint(x: 0.9, y: 0.5))
        session.drag(to: CGPoint(x: 0.51, y: 0.5))
        session.endDrag()
        #expect(session.pickingDirection == .pull && !panel.model.hasChanges && !panel.model.history.canUndo)
        session.tap(nil, at: CGPoint(x: 0.51, y: 0.5))
        #expect(session.pickingDirection == .pull && !panel.model.hasChanges)
    }

    @Test func aTapSetsAPullTowardsItButNoSqueeze() async {
        let panel = await picked(), session = panel.session
        session.startDirectionPick(.squeeze)
        session.tap(nil, at: CGPoint(x: 0.9, y: 0.5))
        #expect(session.pickingDirection == .squeeze && !panel.model.hasChanges && panel.model.selectedId == id)
        session.startDirectionPick(.pull)
        session.tap(HoldDirectionPanel.second, at: CGPoint(x: 0.5, y: 0.6))
        #expect(session.pickingDirection == nil && panel.model.selectedId == id && close(panel.model.selected?.pull, 0, 0.1))
    }

    @Test func aSecondFingerTakesTheDragBackAndTheQuestionStays() async {
        let panel = await picked(), session = panel.session
        session.startDirectionPick(.pull)
        _ = session.beginDrag(at: .zero, onPicked: true)
        session.drag(to: CGPoint(x: 0.9, y: 0.5))
        session.cancelDrag()
        #expect(session.pickingDirection == .pull && !panel.model.hasChanges && !panel.model.history.canUndo)
    }

    @Test func theMagnifierDoesNotComeMeanwhile() async {
        let panel = await picked(), stage = HoldStageView(session: panel.session)
        stage.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
        let photo = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 200)).image { _ in }
        stage.show(photo, HoldStageState(holds: panel.model.holds, selectedId: id))
        stage.layoutIfNeeded()
        #expect(stage.takesLoupe(at: CGPoint(x: 20, y: 20)))
        panel.session.startDirectionPick(.pull)
        #expect(!stage.takesLoupe(at: CGPoint(x: 20, y: 20)))
    }

    @Test func whatEndsTheQuestion() async {
        let holds = [Panel.hold(), Panel.hold(HoldDirectionPanel.second, x: 0.8)]
        let enders: [(String, @MainActor (HoldEditorSession) async -> Void)] = [
            ("another pick", { $0.model.selectedId = HoldDirectionPanel.second; $0.model.selectedId = HoldDirectionPanel.first }),
            ("another tool", { $0.choose(.shape); $0.choose(.select) }), ("undo", { $0.undo() }), ("redo", { $0.redo() }),
            ("save", { await $0.save() }), ("cut", { $0.beginJoinOrCut { _ in } }), ("cancel", { $0.cancelDirectionPick() }),
        ]
        for (what, end) in enders {
            let session = await picked(holds).session
            session.startDirectionPick(.pull)
            #expect(session.pickingDirection == .pull)
            await end(session)
            #expect(session.pickingDirection == nil, "\(what)")
        }
    }

    @Test func theStraightWaysAndUndosWords() async {
        let panel = await picked([Panel.hold(name: "Big jug")]), session = panel.session
        session.startDirectionPick(.pull)
        session.setPull(dx: 0, dy: -1)
        #expect(close(panel.model.selected?.pull, 0, -0.175) && session.pickingDirection == nil)
        session.undo()
        #expect(session.stepNotice?.text == "Undone: changing the pull direction of Big jug")
        panel.model.change(id) { $0.name = nil }
        panel.model.change(id) { $0.squeeze = down }
        session.undo()
        #expect(session.stepNotice?.text == "Undone: changing the squeeze")
    }

    @Test func theArrowsAreThePullAndBothOfTheSqueeze() {
        let hold = EditedHold(Panel.hold(pull: down, squeeze: across))
        #expect(HoldStageView.arrows(of: hold, size: CGSize(width: 400, height: 800)).count == 3)
    }
}

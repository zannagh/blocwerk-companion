import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// The "Pull" tool: from hold to hold as on the web. The photo shows at 400 by 800 points.
@MainActor
struct HoldPullToolTests {
    private typealias Panel = HoldDirectionPanel
    private let first = HoldDirectionPanel.first
    private let second = HoldDirectionPanel.second

    private func open() async -> Panel {
        let panel = await Panel.open([Panel.hold(), Panel.hold(HoldDirectionPanel.second, x: 0.8)])
        panel.session.choose(.pull)
        return panel
    }

    private func hold(_ id: UUID, in panel: Panel) -> EditedHold? {
        panel.model.holds.first { hold in hold.id == id }
    }

    @Test func pullStandsBehindMark() {
        #expect(HoldEditorTool.mark.relatives == [.mark, .pull])
        #expect(HoldEditorTool.bar(active: .pull)[4] == .pull && HoldEditorTool.bar(active: .select)[4] == .mark)
    }

    @Test func aDragFromAHoldsMiddlePointsItAndChoosesNothing() async throws {
        let panel = await open(), session = panel.session
        #expect(session.beginDrag(at: CGPoint(x: 0.51, y: 0.5), onPicked: false))
        session.drag(to: CGPoint(x: 0.5, y: 0.7))
        session.endDrag()
        let pull = try #require(hold(first, in: panel)?.pull)
        #expect(pull.dx == 0 && pull.dy > 0)
        #expect(panel.model.selectedId == nil && panel.model.hasChanges)
        session.undo()
        #expect(hold(first, in: panel)?.pull == nil)
    }

    @Test func aDragAwayFromEveryMiddleMovesThePhoto() async {
        let panel = await open()
        #expect(!panel.session.beginDrag(at: CGPoint(x: 0.2, y: 0.2), onPicked: false))
        #expect(!panel.model.hasChanges)
    }

    @Test func whileAHoldIsChosenEveryTapPointsThatOne() async throws {
        let panel = await open(), session = panel.session
        session.tap(first, at: CGPoint(x: 0.5, y: 0.5))
        #expect(panel.model.selectedId == first && session.aimsPull)
        // On the other hold: it is what the first is pulled toward, not the next one chosen.
        session.tap(second, at: CGPoint(x: 0.8, y: 0.5))
        let pull = try #require(hold(first, in: panel)?.pull)
        #expect(pull.dx > 0 && pull.dy == 0)
        #expect(panel.model.selectedId == first && hold(second, in: panel)?.pull == nil)
    }

    @Test func aSqueezeIsDrawnAcrossAHoldAndChoosesIt() async throws {
        let panel = await open(), session = panel.session
        session.pullMode = .squeeze
        // Beside the hold, on the thumb side, within reach.
        #expect(session.beginDrag(at: CGPoint(x: 0.42, y: 0.5), onPicked: false))
        session.drag(to: CGPoint(x: 0.6, y: 0.5))
        session.endDrag()
        let axis = try #require(hold(first, in: panel)?.squeeze)
        #expect(axis.dx > 0 && axis.dy == 0)
        #expect(panel.model.selectedId == first && !session.aimsPull)
        // A tap only chooses here.
        session.tap(second, at: CGPoint(x: 0.8, y: 0.5))
        #expect(panel.model.selectedId == second && hold(second, in: panel)?.squeeze == nil)
    }

    @Test func aSecondFingerTakesTheDragBack() async {
        let panel = await open(), session = panel.session
        #expect(session.beginDrag(at: CGPoint(x: 0.5, y: 0.5), onPicked: false))
        session.drag(to: CGPoint(x: 0.5, y: 0.7))
        session.cancelDrag()
        #expect(hold(first, in: panel)?.pull == nil && panel.model.selectedId == nil && !panel.model.hasChanges)
    }
}

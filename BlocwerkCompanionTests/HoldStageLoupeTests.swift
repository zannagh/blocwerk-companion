import Testing
import UIKit
@testable import Blocwerk

/// The magnifier on the bare photo: where a resting finger brings it, and what lifting it does.
@MainActor
struct HoldStageLoupeTests {
    private let id = UUID()
    /// The picked hold's middle on the screen, and a spot of bare photo.
    private let onHold = CGPoint(x: 200, y: 400)
    private let bare = CGPoint(x: 100, y: 200)
    private let away = CGPoint(x: 140, y: 240)

    /// A square photo of 800 points in a stage of 400 by 800, its picked hold in the middle.
    private func stage(_ tool: HoldEditorTool, in window: UIWindow? = nil) async -> HoldStageView {
        let loaded = [PanelHold(
            id: id, x: 0.5, y: 0.5, radius: 0.05, shapePoints: nil, color: "blue", hasProposedColor: false, category: "Hand",
            material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false)]
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in loaded }, save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        let session = HoldEditorSession(model: model, tools: nil)
        session.choose(tool)
        model.selectedId = id
        let stage = HoldStageView(session: session)
        stage.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
        window?.addSubview(stage)
        let photo = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 100)).image { _ in }
        stage.show(photo, HoldStageState(holds: model.holds, selectedId: id, showsPoints: session.isShaping))
        stage.layoutIfNeeded()
        return stage
    }

    private func press(_ stage: HoldStageView, _ press: FakeRest, _ state: UIGestureRecognizer.State, at spot: CGPoint) {
        press.spot = spot
        press.state = state
        stage.pressedLoupe(press)
    }

    @Test func itWaitsAQuarterSecondForAFingerThatHardlyMoves() async throws {
        let stage = await stage(.add)
        let press = try #require(
            stage.gestureRecognizers?.first { $0.name == HoldStageView.loupeName } as? UILongPressGestureRecognizer)
        #expect(press.minimumPressDuration == 0.25 && press.allowableMovement == 10 && press.numberOfTouchesRequired == 1)
        let tap = try #require(stage.gestureRecognizers?.first { $0 is UITapGestureRecognizer })
        #expect(!stage.gestureRecognizer(press, shouldRecognizeSimultaneouslyWith: tap), "lifting it must not also tap")
    }

    @Test func withAddTheHoldComesWhereTheFingerLifts() async throws {
        let stage = await stage(.add), finger = FakeRest(), before = stage.viewport
        press(stage, finger, .began, at: bare)
        #expect(stage.lens.isShown)
        press(stage, finger, .changed, at: CGPoint(x: 140, y: 240))
        #expect(!stage.session.model.hasChanges)
        press(stage, finger, .ended, at: CGPoint(x: 140, y: 240))
        #expect(!stage.lens.isShown && stage.viewport == before)
        let added = try #require(stage.session.model.holds.first { $0.isNew })
        #expect(abs(added.x - 0.425) < 1e-9 && abs(added.y - 0.3) < 1e-9)
    }

    @Test func besideThePhotoAndWithAnotherToolLiftingDoesNothing() async {
        for (tool, spot) in [(HoldEditorTool.add, CGPoint(x: -300, y: 200)), (.select, away), (.remove, onHold), (.name, away)] {
            let stage = await stage(tool), finger = FakeRest()
            press(stage, finger, .began, at: bare)
            press(stage, finger, .ended, at: spot)
            #expect(!stage.session.model.hasChanges && stage.session.model.selectedId == id, "\(tool)")
            #expect(stage.session.removalId == nil)
        }
    }

    /// A finger that rests on a hold and lifts there, a little shaky, was a slow tap.
    @Test func liftedWhereItRestedItIsATap() async {
        let shaky = CGPoint(x: onHold.x + 4, y: onHold.y - 4)
        for tool in [HoldEditorTool.select, .name] {
            let stage = await stage(tool), finger = FakeRest(), model = stage.session.model
            model.selectedId = nil
            stage.show(stage.photo!, HoldStageState(holds: model.holds))
            #expect(stage.takesLoupe(at: onHold))
            press(stage, finger, .began, at: onHold)
            press(stage, finger, .changed, at: shaky)
            press(stage, finger, .ended, at: shaky)
            #expect(model.selectedId == id && !model.hasChanges, "\(tool)")
            // Out and back again it only looked.
            model.selectedId = nil
            press(stage, finger, .began, at: onHold)
            press(stage, finger, .changed, at: away)
            press(stage, finger, .ended, at: onHold)
            #expect(model.selectedId == nil, "\(tool)")
        }
        let mark = await stage(.mark), finger = FakeRest()
        press(mark, finger, .began, at: onHold)
        press(mark, finger, .ended, at: onHold)
        #expect(mark.session.model.marked == [id])
    }

    @Test func aSecondFingerTakesItAway() async {
        let stage = await stage(.add), finger = FakeRest()
        press(stage, finger, .began, at: bare)
        finger.fingers = 1
        #expect(!stage.loupeReceives(finger, at: CGPoint(x: 300, y: 600)))
        #expect(!stage.lens.isShown)
        press(stage, finger, .ended, at: bare)
        #expect(!stage.session.model.hasChanges)
    }

    @Test func notOnThePickedHoldThatAFingerDrags_NorOnTheShapedOutline() async {
        let select = await stage(.select)
        #expect(!select.takesLoupe(at: onHold) && select.takesLoupe(at: bare))
        for tool in [HoldEditorTool.name, .add, .remove] {
            #expect(await stage(tool).takesLoupe(at: onHold), "\(tool)")
        }
        let shape = await stage(.shape)
        #expect(!shape.takesLoupe(at: onHold) && shape.takesLoupe(at: bare))
        shape.session.outlineTool = .brush
        shape.show(shape.photo!, HoldStageState(
            holds: shape.session.model.holds, selectedId: id, showsPoints: true, outlineTool: .brush))
        #expect(!shape.takesLoupe(at: bare))
    }

    /// "Pull" and "Squeeze": a finger may rest on a hold before it draws.
    @Test func notWhereAPullOrASqueezeIsDrawn() async {
        let stage = await stage(.pull)
        #expect(!stage.takesLoupe(at: onHold) && stage.takesLoupe(at: bare))
        stage.session.pullMode = .squeeze
        #expect(!stage.takesLoupe(at: onHold) && stage.takesLoupe(at: bare))
    }

    @Test func notWhileACutIsDrawn() async {
        let stage = await stage(.shape)
        stage.show(stage.photo!, HoldStageState(holds: stage.session.model.holds, toolStep: .drawing(id, [])))
        #expect(!stage.takesLoupe(at: bare))
    }

    @Test func itLiesInTheWindowAndGoesWithTheStage() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.isHidden = false
        let stage = await stage(.add, in: window), finger = FakeRest()
        press(stage, finger, .began, at: CGPoint(x: 120, y: 320))
        #expect(window.subviews.last === stage.lens.view)
        stage.removeFromSuperview()
        #expect(!stage.lens.isShown)
        #expect(await eventually(10) { stage.lens.view.superview == nil })
        window.isHidden = true
    }
}

private final class FakeRest: UILongPressGestureRecognizer {
    var fingers = 0
    var spot = CGPoint.zero
    private var phase = UIGestureRecognizer.State.possible

    override var numberOfTouches: Int {
        fingers
    }

    override var state: UIGestureRecognizer.State {
        get { phase }
        set { phase = newValue }
    }

    override func location(in view: UIView?) -> CGPoint {
        spot
    }
}

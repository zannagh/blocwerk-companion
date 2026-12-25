import Testing
import UIKit
@testable import Blocwerk

/// A tap of the eraser on a point of the outline removes that point.
@MainActor
struct OutlineEraserTapTests {
    private let id = UUID()
    private static let square = [(-0.1, -0.1), (0.1, -0.1), (0.1, 0.1), (-0.1, 0.1)].map { DocumentPoint(dx: $0.0, dy: $0.1) }

    /// The photo is 800 points wide in a stage of 400 by 800; the hold's corners are 80 points from its middle at 200, 400.
    private func stage(_ points: [DocumentPoint]) async -> HoldStageView {
        let hold = PanelHold(
            id: id, x: 0.5, y: 0.5, radius: 0.02, shapePoints: points, color: "blue", hasProposedColor: false, category: "Hand",
            material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false)
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in [hold] }, save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        let session = HoldEditorSession(model: model, tools: nil)
        session.choose(.shape)
        session.outlineTool = .eraser
        model.selectedId = id
        let stage = HoldStageView(session: session)
        stage.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
        show(stage)
        stage.layoutIfNeeded()
        return stage
    }

    private func show(_ stage: HoldStageView) {
        let photo = stage.photo ?? UIGraphicsImageRenderer(size: CGSize(width: 100, height: 100)).image { _ in }
        stage.show(photo, HoldStageState(
            holds: stage.session.model.holds, selectedId: id, showsPoints: true, outlineTool: .eraser))
    }

    private func tap(_ stage: HoldStageView, at spot: CGPoint) {
        let finger = StubPress(target: nil, action: nil)
        finger.spot = spot
        for phase in [UIGestureRecognizer.State.began, .ended] {
            finger.phase = phase
            stage.pressedPoint(finger)
            show(stage)
        }
    }

    @Test func aTapOnAPointRemovesIt_AsOneStep() async {
        let stage = await stage(Self.square)
        #expect(stage.handles.count == 4)
        tap(stage, at: CGPoint(x: 284, y: 316))
        #expect(stage.session.model.selected?.shapePoints?.count == 3 && stage.session.model.notice == nil)
        stage.session.undo()
        #expect(stage.session.model.selected?.shapePoints == Self.square && !stage.session.model.history.canUndo)
    }

    @Test func aTapBesideEveryPointPaints() async {
        let stage = await stage(Self.square)
        tap(stage, at: CGPoint(x: 280, y: 400))
        #expect((stage.session.model.selected?.shapePoints?.count ?? 0) > 4)
        #expect(OutlineCheck.area(stage.session.model.selected?.shapePoints ?? []) < 0.04)
    }

    @Test func threePointsStay() async {
        let three = Array(Self.square.prefix(3)), stage = await stage(three)
        tap(stage, at: CGPoint(x: 280, y: 320))
        #expect(stage.session.model.notice == HoldEditorSession.threeStay)
        #expect(stage.session.model.selected?.shapePoints == three && !stage.session.model.history.canUndo)
    }
}

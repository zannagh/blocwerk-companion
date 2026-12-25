import CoreGraphics
import Foundation
import Testing
import UIKit
@testable import Blocwerk

/// Tilting a hold's outline as a plate, by the web's rule.
@MainActor
struct OutlineTiltTests {
    private let id = UUID()
    private static let square = [(-0.1, -0.1), (0.1, -0.1), (0.1, 0.1), (-0.1, 0.1)].map { DocumentPoint(dx: $0.0, dy: $0.1) }
    private static let start = CGPoint(x: 0.5, y: 0.5)
    /// 0.5 radians sideways and 0.4 up.
    private static let end = CGPoint(x: 0.53125, y: 0.475)

    private func session(_ points: [DocumentPoint]?, control: [DocumentPoint]? = nil) async -> HoldEditorSession {
        let hold = PanelHold(
            id: id, x: 0.5, y: 0.5, radius: 0.02, shapePoints: control.map(OutlineSpline.densify) ?? points, color: "blue",
            hasProposedColor: false, category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false,
            isVirtual: false, shapeControlPoints: control)
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in [hold] }, save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        let session = HoldEditorSession(model: model, tools: nil)
        session.choose(.shape)
        session.outlineTool = .tilt
        model.selectedId = id
        return session
    }

    private func drag(_ session: HoldEditorSession, to end: CGPoint = end) {
        session.beginTilt(at: Self.start)
        session.tilt(to: CGPoint(x: 0.51, y: 0.51))
        session.tilt(to: end)
    }

    private func close(_ points: [DocumentPoint]?, _ expected: [(Double, Double)]) -> Bool {
        points?.count == expected.count
            && zip(points ?? [], expected).allSatisfy { abs($0.dx - $1.0) < 1e-9 && abs($0.dy - $1.1) < 1e-9 }
    }

    @Test func aDragTiltsTheOutlineFromHowItWas_AsOneStep() async {
        let session = await session(Self.square)
        drag(session)
        session.endTilt()
        #expect(close(session.model.selected?.shapePoints, [
            (-0.10526850677062051, -0.09110266698834388), (0.07394636262432057, -0.09858234667116378),
            (0.10761325103281699, 0.09313188220422204), (-0.06482964192270685, 0.08642829758998469),
        ]))
        session.undo()
        #expect(session.model.selected?.shapePoints == Self.square && !session.model.history.canUndo)
        #expect(session.stepNotice?.text == "Undone: changing the outline")
    }

    @Test func aSmoothOutlinesPointsAreTiltedAndTheCurveGoesThroughThem() async {
        let session = await session(nil, control: Self.square)
        drag(session)
        session.endTilt()
        let outline = session.model.selected?.outline
        let points = Self.square.compactMap { OutlineTilt.tilted($0, angleX: 0.4, angleY: 0.5) }
        #expect(close(outline?.control, points.map { ($0.dx, $0.dy) }))
        #expect(outline?.points == OutlineSpline.densify(outline?.control ?? []))
    }

    @Test func aCircleGetsAnOutlineFirst_InTheSameStep() async {
        let session = await session(nil)
        drag(session)
        session.endTilt()
        #expect(session.model.selected?.shapePoints?.count == 20 && session.model.notice == nil)
        session.undo()
        #expect(session.model.selected?.outline == .circle && !session.model.history.canUndo)
    }

    @Test func theAnglesStopAtTheLimit() async {
        let session = await session(Self.square)
        drag(session, to: CGPoint(x: 0.9, y: 0.5))
        let far = session.model.selected?.shapePoints
        // Twice the limit already, and still the same.
        session.tilt(to: CGPoint(x: 0.5 + 2 * OutlineTilt.limit / 16, y: 0.5))
        #expect(session.model.selected?.shapePoints == far && far != Self.square)
    }

    @Test func aScaleThatCannotBeDrawnIsRefused() {
        #expect(OutlineTilt.tilted(DocumentPoint(dx: 2, dy: 0), angleX: 0, angleY: 1.2) == nil)
    }

    @Test func aTapChangesNothingAndASecondFingerPutsItBack() async {
        let session = await session(Self.square)
        session.beginTilt(at: Self.start)
        session.endTilt()
        #expect(!session.model.history.canUndo)
        let stage = HoldStageView(session: session)
        stage.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
        let photo = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 100)).image { _ in }
        stage.show(photo, HoldStageState(holds: session.model.holds, selectedId: id, showsPoints: true, outlineTool: .tilt))
        stage.layoutIfNeeded()
        let finger = StubPress(target: nil, action: nil)
        finger.spot = CGPoint(x: 200, y: 400)
        finger.phase = .began
        stage.pressedPoint(finger)
        finger.spot = CGPoint(x: 230, y: 380)
        finger.phase = .changed
        stage.pressedPoint(finger)
        #expect(session.model.selected?.shapePoints != Self.square && session.isReshaping && !stage.lens.isShown)
        #expect(!stage.gestureRecognizer(stage.pointPress, shouldReceive: UITouch()))
        #expect(session.model.selected?.shapePoints == Self.square && !session.model.history.canUndo && !session.isReshaping)
    }
}

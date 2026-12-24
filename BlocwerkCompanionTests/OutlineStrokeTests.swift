import Testing
import UIKit
@testable import Blocwerk

/// Painting on a hold's outline in the editor, from the finger to what is saved.
@MainActor
struct OutlineStrokeTests {
    private let id = UUID()
    private static let square = [(-0.1, -0.1), (0.1, -0.1), (0.1, 0.1), (-0.1, 0.1)].map { DocumentPoint(dx: $0.0, dy: $0.1) }

    /// The photo is 800 points wide in a stage of 400 by 800 that shows its middle; the hold's corners are 80 points
    /// from its middle at 200, 400.
    private func stage(_ tool: OutlineTool, x: Double = 0.5, control: [DocumentPoint]? = nil) async -> HoldStageView {
        let hold = PanelHold(
            id: id, x: x, y: 0.5, radius: 0.02, shapePoints: control.map(OutlineSpline.densify) ?? Self.square, color: "blue",
            hasProposedColor: false, category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false,
            isVirtual: false, shapeControlPoints: control)
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in [hold] }, save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        let session = HoldEditorSession(model: model, tools: nil)
        session.choose(.shape)
        session.outlineTool = tool
        model.selectedId = id
        let stage = HoldStageView(session: session)
        stage.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
        show(stage)
        stage.layoutIfNeeded()
        return stage
    }

    private func show(_ stage: HoldStageView) {
        let photo = stage.photo ?? UIGraphicsImageRenderer(size: CGSize(width: 100, height: 100)).image { _ in }
        let session = stage.session
        stage.show(photo, HoldStageState(
            holds: session.model.holds, selectedId: id, showsPoints: session.isShaping, outlineTool: session.outlineTool,
            pickedPoint: session.pickedPoint))
    }

    private func stroke(_ stage: HoldStageView, _ spots: [CGPoint], ends: UIGestureRecognizer.State = .ended) {
        let finger = StubPress(target: nil, action: nil)
        for (index, spot) in spots.enumerated() {
            press(stage, finger, index == 0 ? .began : .changed, at: spot)
        }
        press(stage, finger, ends, at: spots[spots.count - 1])
    }

    private func press(_ stage: HoldStageView, _ press: StubPress, _ state: UIGestureRecognizer.State, at spot: CGPoint) {
        press.spot = spot
        press.phase = state
        stage.pressedPoint(press)
        show(stage)
    }

    private func area(_ stage: HoldStageView) -> Double {
        OutlineCheck.area(stage.session.model.selected?.shapePoints ?? [])
    }

    /// The outline's left end is on the photo's edge or less than a cell of the grid before it, never beyond.
    private func reachesEdge(_ stage: HoldStageView, at edge: Double) -> Bool {
        let left = stage.session.model.selected?.shapePoints?.map(\.dx).min() ?? 1
        return left >= edge && left < edge + 0.001
    }

    @Test func aStrokeAddsOrTakesAway_AsOneStep_AndThePhotoStays() async {
        for (tool, grows) in [(OutlineTool.brush, true), (.eraser, false)] {
            let stage = await stage(tool), before = stage.viewport
            stroke(stage, [CGPoint(x: 280, y: 400), CGPoint(x: 290, y: 400), CGPoint(x: 300, y: 400)])
            #expect(grows ? area(stage) > 0.0401 : area(stage) < 0.0399)
            #expect(stage.viewport == before && !stage.session.isReshaping && stage.session.model.notice == nil)
            stage.session.undo()
            #expect(stage.session.model.selected?.shapePoints == Self.square && !stage.session.model.history.canUndo)
        }
    }

    @Test func aTapPaintsOneSpot() async {
        let stage = await stage(.brush)
        stroke(stage, [CGPoint(x: 280, y: 400)])
        // Half of a circle of 18 points, on a photo of 800 points; tracing moves an edge by up to half a cell of the grid.
        let halfCircle = Double.pi * 18 * 18 / 2 / 640_000
        #expect(abs(area(stage) - 0.04 - halfCircle) < 0.0004)
    }

    @Test func aStrokeThatDoesNothingSaysWhy() async {
        for (tool, radius, spot, text) in [
            (OutlineTool.brush, 18, CGPoint(x: 350, y: 100), HoldEditorSession.startOnHold),
            (.eraser, 18, CGPoint(x: 200, y: 400), HoldEditorSession.startAtEdge),
            (.eraser, 200, CGPoint(x: 200, y: 400), HoldEditorSession.somethingStays),
        ] as [(OutlineTool, CGFloat, CGPoint, String)] {
            let stage = await stage(tool)
            stage.session.brushRadius = radius
            stroke(stage, [spot])
            #expect(stage.session.model.notice == text)
            #expect(stage.session.model.selected?.shapePoints == Self.square && !stage.session.model.history.canUndo)
        }
    }

    @Test func aSecondFingerTakesTheStrokeBack() async {
        let stage = await stage(.brush)
        stroke(stage, [CGPoint(x: 280, y: 400), CGPoint(x: 300, y: 400)], ends: .cancelled)
        #expect(stage.session.model.selected?.shapePoints == Self.square && !stage.session.model.history.canUndo)
    }

    /// The other hand uses a button while the finger paints: what is painted counts, the rest of the way does not.
    @Test func aButtonEndsTheStroke() async {
        let stage = await stage(.brush), finger = StubPress(target: nil, action: nil)
        press(stage, finger, .began, at: CGPoint(x: 280, y: 400))
        press(stage, finger, .changed, at: CGPoint(x: 300, y: 400))
        stage.session.outlineTool = .points
        show(stage)
        let painted = area(stage)
        #expect(painted > 0.0401 && stage.pressStart == nil)
        press(stage, finger, .changed, at: CGPoint(x: 380, y: 400))
        press(stage, finger, .ended, at: CGPoint(x: 380, y: 400))
        #expect(area(stage) == painted)
        stage.session.undo()
        #expect(stage.session.model.selected?.shapePoints == Self.square)
    }

    @Test func aSmoothOutlineIsPaintedOnAsItIsDrawn() async {
        let stage = await stage(.brush, control: Self.square), before = area(stage)
        stroke(stage, [CGPoint(x: 200, y: 300)])
        #expect(stage.session.model.selected?.outline.isSmooth == false)
        #expect(area(stage) > before && area(stage) < before + 0.002)
    }

    @Test func paintEndsAtThePhotosEdge() async {
        let stage = await stage(.brush, x: 0.1)
        stage.viewport?.pan(by: CGPoint(x: 400, y: 0))
        let edge = stage.viewport?.frame.minX ?? 0
        // Along the edge and past the hold's end, which is at 480.
        stroke(stage, [CGPoint(x: edge - 5, y: 460), CGPoint(x: edge - 5, y: 480), CGPoint(x: edge - 5, y: 520)])
        #expect(stage.session.model.notice == nil && area(stage) > 0.0401)
        #expect(reachesEdge(stage, at: -0.1))
    }

    /// A tap beside the photo and a stroke slanting out of it, where the paint is wider beyond the edge than at it.
    @Test func paintAcrossThePhotosEdgeIsTaken() async {
        for way in [[CGPoint(x: -9, y: 400)], [CGPoint(x: 10, y: 480), CGPoint(x: -5, y: 495), CGPoint(x: -20, y: 510)]] {
            let stage = await stage(.brush, x: 0.11)
            stage.viewport?.pan(by: CGPoint(x: 400, y: 0))
            let edge = stage.viewport?.frame.minX ?? 0
            stroke(stage, way.map { CGPoint(x: edge + $0.x, y: $0.y) })
            #expect(stage.session.model.notice == nil && stage.session.model.hasChanges)
            #expect(area(stage) > 0.04)
            #expect(reachesEdge(stage, at: -0.11))
        }
    }

    @Test func theWholePhotoEndsTheStroke() async {
        let stage = await stage(.brush), finger = StubPress(target: nil, action: nil)
        press(stage, finger, .began, at: CGPoint(x: 280, y: 400))
        press(stage, finger, .changed, at: CGPoint(x: 300, y: 400))
        let painted = area(stage)
        stage.session.showWholePhoto()
        press(stage, finger, .changed, at: CGPoint(x: 200, y: 600))
        press(stage, finger, .ended, at: CGPoint(x: 200, y: 600))
        #expect(painted > 0.0401 && area(stage) == painted && !stage.session.isReshaping)
    }

    @Test func twoFingersThatOnlyRestPaintNothing() async {
        let stage = await stage(.brush), finger = StubPress(target: nil, action: nil)
        press(stage, finger, .began, at: CGPoint(x: 280, y: 400))
        #expect(!stage.gestureRecognizer(stage.pointPress, shouldReceive: UITouch()))
        press(stage, finger, .ended, at: CGPoint(x: 280, y: 400))
        #expect(stage.session.model.selected?.shapePoints == Self.square && !stage.session.model.history.canUndo)
    }

    @Test func oneFingerPaintsAnywhere_WithPointsOnlyOnThem() async {
        let stage = await stage(.brush), beside = CGPoint(x: 350, y: 100)
        #expect(stage.takesOutline(at: beside) && stage.handles.isEmpty)
        stage.session.outlineTool = .points
        show(stage)
        #expect(!stage.takesOutline(at: beside) && stage.handles.count == 4)
    }

    /// The magnifier stands as far above the brush as above a point, and the whole brush fits into it.
    @Test func theMagnifierMakesRoomForTheBrush() {
        let finger = CGPoint(x: 100, y: 300)
        #expect(LensPlacement.place(finger: finger, reach: 44, size: 140)?.center == CGPoint(x: 100, y: 162))
        #expect(LensPlacement.place(finger: finger, reach: 70, size: 140) == nil)
        #expect(OutlineLensView.factor(pixels: 4000, shown: 800, brush: 18) == 2)
        #expect(OutlineLensView.factor(pixels: 4000, shown: 800, brush: 44) == CGFloat(54) / 44)
    }
}

private final class StubPress: UILongPressGestureRecognizer {
    var spot = CGPoint.zero
    var phase = UIGestureRecognizer.State.possible

    override var state: UIGestureRecognizer.State {
        get { phase }
        set { phase = newValue }
    }

    override func location(in view: UIView?) -> CGPoint {
        spot
    }
}

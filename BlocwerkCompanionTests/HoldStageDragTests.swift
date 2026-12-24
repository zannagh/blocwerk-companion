import Testing
import UIKit
@testable import Blocwerk

/// What one finger's drag moves: the picked hold if the finger came down on it, else the photo.
@MainActor
struct HoldStageDragTests {
    private let id = UUID()

    /// A square photo of 800 points in a stage of 400 by 800, its picked hold in the middle, at 200, 400.
    private func stage() async -> HoldStageView {
        let loaded = [PanelHold(
            id: id, x: 0.5, y: 0.5, radius: 0.02, shapePoints: nil, color: "blue", hasProposedColor: false, category: "Hand",
            material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false)]
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in loaded },
            save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        model.selectedId = id
        let stage = HoldStageView(session: HoldEditorSession(model: model, tools: nil))
        stage.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
        let photo = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 100)).image { _ in }
        stage.show(photo, HoldStageState(holds: model.holds, selectedId: id))
        stage.layoutIfNeeded()
        return stage
    }

    /// A small card, its fields, the keyboard, and the keyboard gone, when the card is told to be higher before the stage is:
    /// the picked hold is in the middle of what the card leaves.
    @Test func thePickedHoldIsInTheMiddleAboveTheCard() async throws {
        let stage = await stage(), photo = try #require(stage.photo)
        var state = HoldStageState(holds: stage.session.model.holds, selectedId: id, followsSelection: true)
        for (height, card) in [(800, 180), (800, 480), (400, 300), (800, 480), (800, 180)] as [(CGFloat, CGFloat)] {
            state.obscuredBottom = card
            stage.show(photo, state)
            stage.frame.size.height = height
            stage.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(600))
            let y = try #require(stage.viewport?.screen(CGPoint(x: 0.5, y: 0.5)).y)
            #expect(abs(y - (height - card) / 2) < 1, "\(height) \(card)")
        }
    }

    /// The drag is only known 60 points further on, and its translation does not say where it came from.
    @Test func aFastDragTakesTheHoldTheFingerCameDownOn() async {
        let stage = await stage()
        let before = stage.viewport
        let pan = FakePan(target: nil, action: nil)
        #expect(stage.gestureRecognizer(pan, shouldReceive: FakeTouch(at: CGPoint(x: 200, y: 400))))
        pan.fingers = 1
        pan.spot = CGPoint(x: 260, y: 400)
        pan.state = .began
        stage.panned(pan)
        #expect(stage.isDragging)
        #expect(abs((stage.session.model.selected?.x ?? 0) - 0.575) < 0.000001)
        #expect(stage.viewport == before)
    }

    @Test func aDragThatOnlyCrossesTheHoldMovesThePhoto() async {
        let stage = await stage()
        let before = stage.viewport
        let pan = FakePan(target: nil, action: nil)
        #expect(stage.gestureRecognizer(pan, shouldReceive: FakeTouch(at: CGPoint(x: 100, y: 400))))
        // A second finger's place is not where the drag began.
        pan.fingers = 1
        #expect(stage.gestureRecognizer(pan, shouldReceive: FakeTouch(at: CGPoint(x: 200, y: 400))))
        pan.spot = CGPoint(x: 200, y: 400)
        pan.moved = CGPoint(x: 30, y: 0)
        pan.state = .began
        stage.panned(pan)
        #expect(!stage.isDragging)
        #expect(!stage.session.model.hasChanges)
        #expect(stage.viewport != before)
    }

    @Test func aDragGoesWithAPinchButIsNeverAlsoATap() async throws {
        let stage = await stage()
        let gestures = stage.gestureRecognizers ?? []
        let pan = try #require(gestures.first { $0 is UIPanGestureRecognizer })
        let pinch = try #require(gestures.first { $0 is UIPinchGestureRecognizer })
        let tap = try #require(gestures.first { $0 is UITapGestureRecognizer })
        #expect(stage.gestureRecognizer(pan, shouldRecognizeSimultaneouslyWith: pinch))
        #expect(!stage.gestureRecognizer(pan, shouldRecognizeSimultaneouslyWith: tap))
        #expect(!stage.gestureRecognizer(pinch, shouldRecognizeSimultaneouslyWith: tap))
    }
}

private final class FakeTouch: UITouch {
    private let spot: CGPoint

    init(at spot: CGPoint) {
        self.spot = spot
        super.init()
    }

    override func location(in view: UIView?) -> CGPoint {
        spot
    }
}

private final class FakePan: UIPanGestureRecognizer {
    var fingers = 0
    var spot = CGPoint.zero
    var moved = CGPoint.zero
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

    override func translation(in view: UIView?) -> CGPoint {
        moved
    }
}

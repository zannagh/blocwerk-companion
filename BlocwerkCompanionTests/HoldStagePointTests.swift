import Testing
import UIKit
@testable import Blocwerk

/// A finger on a point of the outline: it takes the point at once, and the magnifier comes when it rests.
@MainActor
struct HoldStagePointTests {
    private let id = UUID()

    /// The photo is 800 points wide in a stage of 400 by 800 that shows its middle; the hold's corners are 80 points
    /// from its middle at 200, 400.
    private func stage(in window: UIWindow? = nil) async -> HoldStageView {
        let corners = [(-0.1, -0.1), (0.1, -0.1), (0.1, 0.1), (-0.1, 0.1)].map { DocumentPoint(dx: $0.0, dy: $0.1) }
        let hold = PanelHold(
            id: id, x: 0.5, y: 0.5, radius: 0.02, shapePoints: corners, color: "blue", hasProposedColor: false, category: "Hand",
            material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false)
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in [hold] }, save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        let session = HoldEditorSession(model: model, tools: nil)
        session.choose(.shape)
        model.selectedId = id
        let stage = HoldStageView(session: session)
        stage.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
        window?.addSubview(stage)
        show(stage)
        stage.layoutIfNeeded()
        return stage
    }

    private func show(_ stage: HoldStageView) {
        let photo = stage.photo ?? UIGraphicsImageRenderer(size: CGSize(width: 100, height: 100)).image { _ in }
        stage.show(photo, HoldStageState(
            holds: stage.session.model.holds, selectedId: id, showsPoints: stage.session.isShaping, pickedPoint: stage.session.pickedPoint))
    }

    private func press(_ stage: HoldStageView, _ press: FakePress, _ state: UIGestureRecognizer.State, at spot: CGPoint) {
        press.spot = spot
        press.state = state
        stage.pressedPoint(press)
        show(stage)
    }

    @Test func aFingerOnAPointMovesIt_AndNotThePhoto() async {
        let stage = await stage(), finger = FakePress(target: nil, action: nil), before = stage.viewport
        press(stage, finger, .began, at: CGPoint(x: 125, y: 325))
        #expect(stage.session.pickedPoint == 0)
        press(stage, finger, .changed, at: CGPoint(x: 122, y: 325))
        #expect(!stage.session.model.hasChanges, "three points are a tap that shakes")
        press(stage, finger, .changed, at: CGPoint(x: 85, y: 325))
        press(stage, finger, .ended, at: CGPoint(x: 85, y: 325))
        // 40 of the photo's 800 points; the point did not jump under the finger, which was 5 beside it.
        #expect(abs((stage.session.model.selected?.shapePoints?[0].dx ?? 0) + 0.15) < 1e-9)
        #expect(stage.viewport == before && stage.session.outlineDrag == nil)
    }

    @Test func onlyAPointUnderTheFingerTakesTheTouch() async {
        let stage = await stage()
        #expect(stage.handle(at: CGPoint(x: 280, y: 480)) == 2)
        #expect(stage.handle(at: CGPoint(x: 200, y: 400)) == nil)
        stage.session.choose(.select)
        show(stage)
        #expect(stage.handle(at: CGPoint(x: 280, y: 480)) == nil)
    }

    @Test func theMagnifierComesWithARestingFinger_OverEverythingInTheWindow_AndGoesWithTheFinger() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.isHidden = false
        let stage = await stage(in: window), above = UIView(), finger = FakePress(target: nil, action: nil)
        window.addSubview(above)
        press(stage, finger, .began, at: CGPoint(x: 120, y: 320))
        #expect(stage.lens.view.superview == nil)
        try await Task.sleep(for: .milliseconds(600))
        #expect(window.subviews.last === stage.lens.view)
        // Straight above the finger, clear of the dot under it.
        #expect(stage.lens.view.center == CGPoint(x: 120, y: 320 - 12 - 24 - 70))
        press(stage, finger, .ended, at: CGPoint(x: 120, y: 320))
        try await Task.sleep(for: .milliseconds(500))
        #expect(stage.lens.view.superview == nil)
        window.isHidden = true
    }

    /// The other hand taps a button while the finger rests on the last point: what is drawn next has fewer of them.
    @Test func aButtonUnderAHeldFingerEndsThePress() async {
        for button in [HoldEditorSession.removePoint, HoldEditorSession.backToCircle, HoldEditorSession.undo] {
            let stage = await stage(), finger = FakePress(target: nil, action: nil)
            press(stage, finger, .began, at: CGPoint(x: 120, y: 480))
            #expect(stage.session.pickedPoint == 3 && stage.pressStart != nil)
            button(stage.session)()
            show(stage)
            #expect(stage.pressStart == nil && !stage.lens.isShown)
            let after = stage.session.model.selected
            press(stage, finger, .changed, at: CGPoint(x: 20, y: 480))
            press(stage, finger, .ended, at: CGPoint(x: 20, y: 480))
            #expect(stage.session.model.selected == after)
        }
    }

    /// Twice as large as on the screen, never past three points per pixel, never smaller than on the screen.
    @Test func theMagnifierEnlargesWhatIsOnTheScreen() {
        #expect(OutlineLensView.factor(pixels: 4000, shown: 800) == 2)
        #expect(abs(OutlineLensView.factor(pixels: 1000, shown: 2000) - 1.5) < 1e-9)
        #expect(OutlineLensView.factor(pixels: 1000, shown: 5000) == 1)
    }
}

private final class FakePress: UILongPressGestureRecognizer {
    var spot = CGPoint.zero
    private var phase = UIGestureRecognizer.State.possible

    override var state: UIGestureRecognizer.State {
        get { phase }
        set { phase = newValue }
    }

    override func location(in view: UIView?) -> CGPoint {
        spot
    }
}

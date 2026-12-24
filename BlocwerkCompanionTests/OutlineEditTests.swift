import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// Reshaping a hold in the editor: what a finger does, undo, and what is saved.
@MainActor
struct OutlineEditTests {
    nonisolated private static let id = UUID()
    private static let square = [(-0.1, -0.1), (0.1, -0.1), (0.1, 0.1), (-0.1, 0.1)].map { DocumentPoint(dx: $0.0, dy: $0.1) }

    nonisolated private static func panelHold(_ points: [DocumentPoint]?, control: [DocumentPoint]? = nil, revision: Int? = 3) -> PanelHold {
        PanelHold(
            id: id, x: 0.5, y: 0.5, radius: 0.02, shapePoints: points, color: "blue", hasProposedColor: false, category: "Hand",
            material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false, revision: revision,
            shapeControlPoints: control)
    }

    private func session(_ hold: PanelHold) async -> HoldEditorSession {
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in [hold] }, save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        let session = HoldEditorSession(model: model, tools: nil)
        session.choose(.shape)
        session.tap(Self.id, at: CGPoint(x: 0.5, y: 0.5))
        session.photoSize = CGSize(width: 1000, height: 1000)
        return session
    }

    private func json(_ session: HoldEditorSession) throws -> [String: Any] {
        let update = try #require(session.model.batch.updated.first)
        return try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(update)) as? [String: Any])
    }

    private func drag(_ session: HoldEditorSession, _ index: Int, by way: CGPoint) {
        let start = CGPoint(x: 0.4, y: 0.4)
        session.beginPoint(index, handles: [0, 1, 2, 3], at: start)
        for step in 1...4 {
            session.dragPoint(to: CGPoint(x: start.x + way.x * Double(step) / 4, y: start.y + way.y * Double(step) / 4))
        }
    }

    @Test func aDragIsOneStepAndSendsOnlyTheOutline() async throws {
        let session = await session(Self.panelHold(Self.square))
        drag(session, 0, by: CGPoint(x: -0.1, y: 0))
        session.endPoint()
        #expect(abs((session.model.selected?.shapePoints?[0].dx ?? 0) + 0.2) < 1e-12)
        let body = try json(session)
        #expect((body["shapePoints"] as? [[String: Double]])?.count == 4)
        #expect(body["expectedRevision"] as? Int == 3 && body["keepAbsent"] as? Bool == true)
        #expect(["shapeControlPoints", "resetToCircle", "x", "color", "category"].allSatisfy { body[$0] == nil })
        session.undo()
        #expect(session.model.selected?.shapePoints == Self.square && !session.model.hasChanges)
        session.redo()
        #expect(session.model.hasChanges)
    }

    /// A finger still holds a point while the other hand uses a button.
    @Test func aButtonEndsTheDragItIsTappedIn() async {
        for button in [HoldEditorSession.removePoint, HoldEditorSession.toggleSmooth, HoldEditorSession.backToCircle] {
            let session = await session(Self.panelHold(Self.square))
            drag(session, 0, by: CGPoint(x: -0.1, y: 0))
            button(session)()
            let after = session.model.selected
            #expect(session.outlineDrag == nil && session.model.notice == nil)
            session.dragPoint(to: .zero)
            session.endPoint()
            #expect(session.model.selected == after)
            session.undo()
            session.undo()
            #expect(!session.model.hasChanges && !session.model.history.canUndo)
        }
    }

    @Test func aSaveChecksTheOutlineUnderTheFinger() async {
        let session = await session(Self.panelHold(Self.square))
        drag(session, 0, by: CGPoint(x: 0.4, y: 0.1))
        #expect(session.model.hasChanges)
        await session.save()
        #expect(session.model.selected?.shapePoints == Self.square && !session.model.hasChanges)
        #expect(session.model.notice == "The outline would cross itself.")
    }

    @Test func aDragIsOverWhenItsHoldHasOtherPoints() async {
        let session = await session(Self.panelHold(Self.square))
        session.beginPoint(3, handles: [0, 1, 2, 3], at: .zero)
        #expect(session.outlineDrag != nil)
        session.model.change(Self.id) { $0.outline = HoldShape(corners: Array(Self.square.prefix(3))) }
        #expect(session.outlineDrag == nil)
        session.dragPoint(to: CGPoint(x: 0.1, y: 0.1))
        #expect(session.model.selected?.shapePoints == Array(Self.square.prefix(3)))
    }

    @Test func anOutlineThatWouldCrossItselfIsNotTaken() async {
        let session = await session(Self.panelHold(Self.square))
        drag(session, 0, by: CGPoint(x: 0.4, y: 0.1))
        session.endPoint()
        #expect(session.model.notice == "The outline would cross itself.")
        #expect(session.model.selected?.shapePoints == Self.square)
        #expect(!session.model.hasChanges && !session.model.history.canUndo)
        // The next try takes the sentence away.
        session.beginPoint(0, handles: [0, 1, 2, 3], at: .zero)
        #expect(session.model.notice == nil)
    }

    @Test func aSecondFingerPutsItBack_ATapOnlyPicks() async {
        let session = await session(Self.panelHold(Self.square))
        drag(session, 0, by: CGPoint(x: -0.1, y: 0))
        session.cancelPoint()
        #expect(session.model.selected?.shapePoints == Self.square && !session.model.history.isOpen)
        session.beginPoint(2, handles: [0, 1, 2, 3], at: .zero)
        session.endPoint()
        #expect(session.pickedPoint == 2 && !session.model.history.canUndo)
    }

    @Test func undoWhileAFingerHoldsThePointEndsTheDrag() async {
        let session = await session(Self.panelHold(Self.square))
        drag(session, 0, by: CGPoint(x: -0.1, y: 0))
        session.undo()
        session.dragPoint(to: CGPoint(x: 0.1, y: 0.1))
        #expect(session.model.selected?.shapePoints == Self.square && !session.model.hasChanges)
    }

    @Test func aCurveIsEditedByItsPointsAndSentWithThem() async throws {
        let session = await session(Self.panelHold(OutlineSpline.densify(Self.square), control: Self.square))
        #expect(!session.model.hasChanges)
        drag(session, 0, by: CGPoint(x: -0.1, y: 0))
        session.endPoint()
        let shape = try #require(session.model.selected?.outline), control = try #require(shape.control)
        #expect(control.count == 4 && shape.points == OutlineSpline.densify(control))
        #expect((try json(session)["shapeControlPoints"] as? [Any])?.count == 4)
        session.toggleSmooth()
        #expect(session.model.selected?.outline == HoldShape(corners: control))
        #expect(try json(session)["shapeControlPoints"] == nil)
    }

    @Test func pointsAreAddedAndRemovedUntilThreeAreLeft() async {
        let session = await session(Self.panelHold(Self.square))
        #expect(session.addPoint(near: CGPoint(x: 0.5, y: 0.4), on: session.photoSize))
        #expect(session.pickedPoint == 1 && session.model.selected?.shapePoints?.count == 5)
        #expect(!session.addPoint(near: CGPoint(x: 0.5, y: 0.5), on: session.photoSize))
        session.removePoint()
        #expect(session.pickedPoint == nil && session.model.selected?.shapePoints?.count == 4)
        for expected in [3, 3] {
            session.pickedPoint = 0
            session.removePoint()
            #expect(session.model.selected?.shapePoints?.count == expected)
        }
        #expect(session.model.notice == HoldEditorSession.threeStay && !HoldEditorText.isSaved(HoldEditorSession.threeStay))
    }

    @Test func thePickedPointGoesWithItsOutline() async {
        let session = await session(Self.panelHold(Self.square))
        session.pickedPoint = 3
        #expect(session.pickedPoint == 3)
        session.model.change(Self.id) { $0.outline = HoldShape(corners: Array(Self.square.prefix(3))) }
        #expect(session.pickedPoint == nil)
    }

    @Test func backToACircleSaysSo() async throws {
        let session = await session(Self.panelHold(Self.square))
        session.backToCircle()
        let body = try json(session)
        #expect(body["resetToCircle"] as? Bool == true && body["shapePoints"] == nil)
        session.toggleSmooth()
        #expect(session.model.selected?.outline == .circle)
    }

    @Test func withoutRevisionsAnOutlineIsSentOnlyWhenItChanged() async throws {
        let session = await session(Self.panelHold(Self.square, revision: nil))
        session.paintHold(Self.id, "red")
        #expect(try json(session)["shapePoints"] == nil)
        drag(session, 0, by: CGPoint(x: -0.1, y: 0))
        session.endPoint()
        #expect(try json(session)["shapePoints"] != nil)
    }

    @Test func someoneElsesOutlineIsNotOverwritten() {
        let base = EditedHold(Self.panelHold(Self.square))
        var mine = base, theirs = base
        mine.outline = .circle
        #expect(mine.replayed(from: base, onto: base).hold.outline == .circle)
        theirs.outline = HoldShape(through: Self.square)
        let (hold, clashed) = mine.replayed(from: base, onto: theirs)
        #expect(clashed && hold.outline == theirs.outline)
    }
}

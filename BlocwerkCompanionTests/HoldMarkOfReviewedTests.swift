import Foundation
import Testing
@testable import Blocwerk

/// `needsReview` does not say that somebody marked the hold: the instance sets it on every hold a detection found and on
/// every one added in an editor. Such a hold can be marked as changed like any other, with one press.
@MainActor
struct HoldMarkOfReviewedTests {
    private let id = HoldDirectionPanel.first

    /// As the instance sends it: only from 1.17.0 on with the key `shapeHoles`.
    private func open(older: Bool) async throws -> HoldEditorSession {
        let json = """
        { "id": "\(id.uuidString)", "x": 0.4, "y": 0.5, "radius": 0.03, "shapePoints": null, "color": "blue",
          "hasProposedColor": false, "category": "Hand", "material": null, "handType": null, "isOnKickboard": false,
          "needsReview": true, "isVirtual": false, "revision": 3\(older ? "" : ", \"shapeHoles\": null") }
        """
        let session = await HoldDirectionPanel.open([try DocumentDecoder.decode(PanelHold.self, from: Data(json.utf8))]).session
        #expect(session.model.takesDirections != older)
        return session
    }

    @Test(arguments: [true, false]) func onePressOnTheCardMarksIt(older: Bool) async throws {
        let session = try await open(older: older), model = session.model
        #expect(!model.marked.contains(id) && !model.hasChanges)
        model.selectedId = id
        session.pressCard(id) { model.toggleMarked(id) }
        #expect(model.batch.markedChanged == [id] && model.batch.count == 1)
        #expect(try HoldDirectionPanel.body(model.batch)
            == "{\"added\":[],\"deleted\":[],\"markedChanged\":[\"\(WallPaths.id(id))\"],\"updated\":[]}")
        session.pressCard(id) { model.toggleMarked(id) }
        #expect(!model.hasChanges)
    }

    @Test(arguments: [true, false]) func oneTapWithTheMarkToolMarksIt(older: Bool) async throws {
        let session = try await open(older: older), model = session.model
        session.choose(.mark)
        session.tap(id, at: .zero)
        #expect(model.batch.markedChanged == [id] && session.markNotice != nil)
        session.undo()
        #expect(!model.hasChanges)
    }
}

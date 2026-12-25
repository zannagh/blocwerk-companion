import Foundation
import Testing
@testable import Blocwerk

/// A hold that was marked as changed before: an instance from 1.17.0 on takes the mark back, an older one cannot, and
/// marking it once more there would lose its pull direction and squeeze.
@MainActor
struct HoldMarkFixedTests {
    private typealias Panel = HoldDirectionPanel
    private let marked = HoldDirectionPanel.first
    private let plain = HoldDirectionPanel.second

    /// As the instance sends them: only from 1.17.0 on with the key `shapeHoles`.
    private func open(older: Bool) async throws -> HoldEditorSession {
        let holds = try [(marked, true), (plain, false)].map { id, needsReview in
            let json = """
            { "id": "\(id.uuidString)", "x": 0.4, "y": 0.5, "radius": 0.03, "shapePoints": null, "color": "blue",
              "hasProposedColor": false, "category": "Hand", "material": null, "handType": null, "isOnKickboard": false,
              "needsReview": \(needsReview), "isVirtual": false, "revision": 3,
              "pull": { "dx": 0.03, "dy": 0.05 }, "squeeze": { "dx": 0.04, "dy": 0 }\(older ? "" : ", \"shapeHoles\": null") }
            """
            return try DocumentDecoder.decode(PanelHold.self, from: Data(json.utf8))
        }
        let session = await Panel.open(holds).session
        #expect(session.model.takesDirections != older)
        return session
    }

    /// What the card's "Changed" does.
    private func press(_ id: UUID, in session: HoldEditorSession) {
        session.model.selectedId = id
        session.pressCard(id) { session.model.toggleMarked(id) }
    }

    @Test func theCardOfAnOlderInstanceLeavesTheMarkAlone() async throws {
        let session = try await open(older: true), model = session.model
        #expect(model.isShownMarked(marked) && model.isMarkFixed(marked))
        press(marked, in: session)
        #expect(!model.hasChanges && !model.history.canUndo && model.batch.markedChanged.isEmpty)
        #expect(model.isShownMarked(marked))
    }

    @Test func theCardOfANewInstanceTakesItBack() async throws {
        let session = try await open(older: false), model = session.model
        #expect(model.isShownMarked(marked) && !model.isMarkFixed(marked))
        press(marked, in: session)
        #expect(model.batch.markedUnchanged == [marked] && model.batch.markedChanged.isEmpty && !model.isShownMarked(marked))
    }

    @Test func theMarkToolOfAnOlderInstanceSaysWhy() async throws {
        let session = try await open(older: true), model = session.model
        session.choose(.mark)
        session.tap(marked, at: .zero)
        #expect(!model.hasChanges && !model.history.canUndo && session.markNotice == nil)
        #expect(model.notice == "The blue hold: Marked as changed. Taking a mark back needs a newer Blocwerk server.")
        session.tap(plain, at: .zero)
        #expect(model.batch.markedChanged == [plain] && model.notice == nil && session.markNotice != nil)
    }

    @Test func theMarkToolOfANewInstanceTakesItBack() async throws {
        let session = try await open(older: false), model = session.model
        session.choose(.mark)
        session.tap(marked, at: .zero)
        #expect(model.batch.markedUnchanged == [marked] && model.batch.markedChanged.isEmpty && model.notice == nil)
        #expect(session.markNotice == "The blue hold: \(HoldEditorText.markTakenBack)")
    }

    /// A mark set here and not saved yet can be taken away on every instance.
    @Test(arguments: [true, false]) func aMarkOfOnesOwnComesAndGoes(older: Bool) async throws {
        let session = try await open(older: older), model = session.model
        press(plain, in: session)
        #expect(model.batch.markedChanged == [plain] && model.isShownMarked(plain) && !model.isMarkFixed(plain))
        press(plain, in: session)
        #expect(!model.hasChanges && !model.isShownMarked(plain))
    }

    /// The rest of a marked hold is still edited there, with the request older instances know.
    @Test func otherEditsOfAMarkedHoldGoToAnOlderInstanceAsBefore() async throws {
        let model = try await open(older: true).model
        model.toggleMarked(marked)
        model.change(marked) { $0.color = "red" }
        let name = WallPaths.id(marked)
        #expect(try Panel.body(model.batch) == "{\"added\":[],\"deleted\":[],\"markedChanged\":[],\"updated\":"
            + "[{\"color\":\"red\",\"colorStillProposed\":false,\"expectedRevision\":3,\"id\":\"\(name)\",\"keepAbsent\":true}]}")
    }
}

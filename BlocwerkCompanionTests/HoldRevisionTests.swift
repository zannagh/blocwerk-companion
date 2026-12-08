import Foundation
import Synchronization
import Testing
@testable import Blocwerk

@MainActor
struct HoldRevisionTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    private let panel = UUID(uuidString: "7A000000-0000-4000-8000-0000000000A1")!
    private let first = UUID(uuidString: "7A000000-0000-4000-8000-000000000001")!
    private let second = UUID(uuidString: "7A000000-0000-4000-8000-000000000002")!

    nonisolated private static func hold(_ id: UUID, color: String? = "blue", revision: Int? = 3) -> PanelHold {
        PanelHold(id: id, x: 0.2, y: 0.5, radius: 0.02, shapePoints: nil, color: color, hasProposedColor: false,
                  category: "Hand", material: nil, handType: "Crimp", isOnKickboard: false, needsReview: false,
                  isVirtual: false, revision: revision)
    }

    private func json(_ update: PanelHoldUpdate) throws -> [String: Any] {
        try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(update)) as? [String: Any])
    }

    @Test func withARevisionOnlyTheChangedFieldsAreSent() throws {
        let read = EditedHold(Self.hold(first))
        var edited = read
        edited.color = nil
        edited.handType = "Jug"
        let body = try json(edited.update(from: read))
        #expect(body["keepAbsent"] as? Bool == true)
        #expect(body["expectedRevision"] as? Int == 3)
        #expect(body["color"] is NSNull, "a cleared colour is sent as null")
        #expect(body["handType"] as? String == "Jug")
        #expect(body["x"] == nil && body["category"] == nil && body["isOnKickboard"] == nil && body["material"] == nil)
        var moved = read
        moved.x = 0.25
        let geometry = try json(moved.update(from: read))
        #expect(geometry["x"] as? Double == 0.25 && geometry["y"] as? Double == 0.5 && geometry["radius"] as? Double == 0.02)
    }

    @Test func withoutARevisionTheWholeStateIsSentAsBefore() throws {
        let read = EditedHold(Self.hold(first, revision: nil))
        var edited = read
        edited.category = "Foot"
        let body = try json(edited.update(from: read))
        #expect(body["keepAbsent"] == nil && body["expectedRevision"] == nil)
        #expect(body["category"] as? String == "Foot")
        #expect(body["color"] as? String == "blue")
        #expect(body["x"] as? Double == 0.2)
    }

    @Test func aStaleHoldTakesItsStateNowAndTheOtherEditsStay() async throws {
        let first = first
        let second = second
        let saves = Mutex(0)
        let model = HoldEditorModel(panelId: panel, source: PanelHoldSource(
            load: { _ in
                // After the stop the instance has the first hold in red, at revision 4.
                saves.withLock { $0 } == 0 ? [Self.hold(first), Self.hold(second)] : [Self.hold(first, color: "red", revision: 4), Self.hold(second)]
            },
            save: { _, batch in
                saves.withLock { $0 += 1 }
                #expect(batch.updated.allSatisfy { $0.keepAbsent && $0.expectedRevision == 3 })
                return .stopped(PanelHoldStopped(
                    message: "Some holds were changed meanwhile.",
                    saved: PanelHoldProgress(stale: [first]),
                    current: [Self.hold(first, color: "red", revision: 4)]))
            }))
        await model.load()
        model.change(first) { $0.color = "yellow" }
        model.change(second) { $0.category = "Foot" }
        await model.save()
        let now = try #require(model.holds.first { $0.id == first })
        #expect(now.color == "red")
        #expect(now.revision == 4)
        #expect(model.batch.updated.map(\.id) == [second])
        #expect(model.failure == HoldEditorText.stale(1))
    }

    @Test func aHoldGoneMidBatchIsAStopWithTheInstancesWords() async throws {
        let gone = "A hold in updated was deleted while the batch was saved. Load the panel's holds again."
        let (session, base) = StubURLProtocol.session { _ in
            (404, Data(#"{"message":"\#(gone)","saved":{"savedIds":{},"updated":[],"stale":[],"markedChanged":[],"deleted":[],"alreadyGone":[],"retired":[]},"current":null}"#.utf8))
        }
        let client = APIClient(baseURL: base, session: session)
        guard case .stopped(let stopped) = try await client.savePanelHolds(wall, panelId: panel, PanelHoldBatch()) else {
            Issue.record("not a stop")
            return
        }
        #expect(stopped.message == gone)
        #expect(stopped.current == nil)
    }
}

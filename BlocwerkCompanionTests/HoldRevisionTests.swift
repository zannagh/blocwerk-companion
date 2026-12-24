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

    nonisolated private static func hold(
        _ id: UUID, color: String? = "blue", category: String = "Hand", revision: Int? = 3, isProposed: Bool = false
    ) -> PanelHold {
        PanelHold(id: id, x: 0.2, y: 0.5, radius: 0.02, shapePoints: nil, color: color, hasProposedColor: isProposed,
                  category: category, material: nil, handType: "Crimp", isOnKickboard: false, needsReview: false,
                  isVirtual: false, revision: revision)
    }

    /// A model over a panel whose first read is `before`, every later read `after` (nil: the read fails), and whose save
    /// stops with `stopped`.
    private func model(
        before: [PanelHold], after: [PanelHold]?, stopped: PanelHoldStopped
    ) -> HoldEditorModel {
        let reads = Mutex(0)
        return HoldEditorModel(panelId: panel, source: PanelHoldSource(
            load: { _ in
                let read = reads.withLock { $0 += 1; return $0 }
                guard read > 1 else {
                    return before
                }
                guard let after else {
                    throw URLError(.notConnectedToInternet)
                }
                return after
            },
            save: { _, _ in .stopped(stopped) }))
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
        #expect(body["name"] == nil)
        for (typed, sent) in [("  Big one ", "Big one "), ("", nil), ("   ", nil)] as [(String, String?)] {
            var named = read
            named.name = "Old"
            let old = named
            named.name = EditedHold.name(typed: typed)
            let name = try json(named.update(from: old))["name"]
            #expect(name as? String == sent && (sent != nil || name is NSNull), "a cleared name is sent as null")
            #expect(named.replayed(from: old, onto: old).hold.name == named.name)
        }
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
        // Both changed the colour: theirs is kept, and the reader is told.
        #expect(model.failure == HoldEditorText.changedMeanwhile(stale: 1, clashes: 1))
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

    @Test func anUnwrittenEditGoesOnTopOfTheirChangeNotOverIt() async throws {
        // Someone recoloured the hold meanwhile (revision 4); the reader changed only the category, and the save stopped
        // before it (another step failed).
        let model = model(
            before: [Self.hold(first)], after: [Self.hold(first, color: "red", revision: 4)],
            stopped: PanelHoldStopped(message: "Stopped", saved: PanelHoldProgress()))
        await model.load()
        model.change(first) { $0.category = "Foot" }
        await model.save()
        let next = try #require(model.batch.updated.first)
        #expect(next.expectedRevision == 4)
        #expect(next.category == "Foot")
        #expect(next.color == nil, "their colour is not sent back over")
        #expect(model.holds.first?.color == "red")
    }

    /// "Keep" changes nothing but that the colour is no longer proposed: that goes on top of their change too.
    @Test func aKeptColourStaysOnAStaleHold() async throws {
        let theirs = Self.hold(first, category: "Foot", revision: 4, isProposed: true)
        let model = model(
            before: [Self.hold(first, isProposed: true)], after: [theirs],
            stopped: PanelHoldStopped(message: "Changed meanwhile", saved: PanelHoldProgress(stale: [first]), current: [theirs]))
        await model.load()
        model.change(first) { $0.colorStillProposed = false }
        await model.save()
        let next = try #require(model.batch.updated.first)
        #expect(next.expectedRevision == 4 && next.color == .some("blue") && !next.colorStillProposed)
        #expect(next.category == nil && model.holds.first?.category == "Foot")
        #expect(model.failure == HoldEditorText.changedMeanwhile(stale: 1, clashes: 0))
    }

    @Test func aColourTheySetWinsOverAKeptOne() async throws {
        let theirs = Self.hold(first, color: "red", revision: 4)
        let model = model(
            before: [Self.hold(first, isProposed: true)], after: [theirs],
            stopped: PanelHoldStopped(message: "Changed meanwhile", saved: PanelHoldProgress(stale: [first]), current: [theirs]))
        await model.load()
        model.change(first) { $0.colorStillProposed = false }
        await model.save()
        #expect(model.holds.first?.color == "red" && !model.hasChanges)
        #expect(model.failure == HoldEditorText.changedMeanwhile(stale: 1, clashes: 1))
    }

    @Test func aStaleHoldWithoutCurrentAndWithoutARereadKeepsItsOldRevision() async throws {
        let model = model(
            before: [Self.hold(first)], after: nil,
            stopped: PanelHoldStopped(message: "Changed meanwhile", saved: PanelHoldProgress(stale: [first]), current: nil))
        await model.load()
        model.change(first) { $0.category = "Foot" }
        await model.save()
        // Nothing says what the hold is now: the edit stays on revision 3, so the next save is refused again.
        #expect(model.batch.updated.first?.expectedRevision == 3)
        #expect(model.failure == HoldEditorText.changedMeanwhile(stale: 1, clashes: 0))
    }

    @Test func aStaleHoldLeftOutOfCurrentTakesTheReread() async throws {
        let model = model(
            before: [Self.hold(first)], after: [Self.hold(first, color: "red", revision: 5)],
            stopped: PanelHoldStopped(message: "Changed meanwhile", saved: PanelHoldProgress(stale: [first]), current: []))
        await model.load()
        model.change(first) { $0.category = "Foot" }
        await model.save()
        let next = try #require(model.batch.updated.first)
        #expect(next.expectedRevision == 5)
        #expect(next.category == "Foot" && next.color == nil)
    }

    @Test func fieldsOnlyTheReaderChangedStayOnAStaleHold() async throws {
        // They changed the colour; the reader changed the colour and the category: the category stays, the colour is theirs.
        let model = model(
            before: [Self.hold(first)], after: [Self.hold(first, color: "red", revision: 4)],
            stopped: PanelHoldStopped(message: "Changed meanwhile", saved: PanelHoldProgress(stale: [first]),
                                      current: [Self.hold(first, color: "red", revision: 4)]))
        await model.load()
        model.change(first) {
            $0.color = "yellow"
            $0.category = "Foot"
        }
        await model.save()
        let now = try #require(model.holds.first)
        #expect(now.color == "red" && now.category == "Foot" && now.revision == 4)
        #expect(model.failure == HoldEditorText.changedMeanwhile(stale: 1, clashes: 1))
    }

    @Test func aClashAfterAnotherStopKeepsWhyItStopped() async throws {
        let model = model(
            before: [Self.hold(first)], after: [Self.hold(first, color: "red", revision: 4)],
            stopped: PanelHoldStopped(message: "An earlier send is still saving.", saved: PanelHoldProgress()))
        await model.load()
        model.change(first) { $0.color = "yellow" }
        await model.save()
        #expect(model.failure == "An earlier send is still saving. " + HoldEditorText.changedMeanwhile(stale: 0, clashes: 1))
    }

    @Test func a409SaysWhyHoldsWereRefusedBesideTheStaleOnes() async throws {
        let long = "A hold's name can have at most 64 characters.", mounted = "A hold mounted on one that was not saved was left out too."
        let refused = try #require(String(data: JSONEncoder().encode(["a": long, "b": mounted, "c": long]), encoding: .utf8))
        let (session, base) = StubURLProtocol.session { _ in
            (409, Data(#"{"message":"\#(long) \#(mounted) Some holds changed.","saved":{"savedIds":{},"updated":[],"stale":["7A000000-0000-4000-8000-000000000001"],"refused":\#(refused),"markedChanged":[],"deleted":[],"alreadyGone":[],"retired":[]},"current":[]}"#.utf8))
        }
        guard case .stopped(let stopped) = try await APIClient(baseURL: base, session: session)
            .savePanelHolds(wall, panelId: panel, PanelHoldBatch()) else {
            Issue.record("not a stop")
            return
        }
        #expect(stopped.refusals == [long, mounted], "each reason once, in the message's order")
        let model = model(before: [Self.hold(first)], after: [Self.hold(first, color: "red", revision: 4)], stopped: stopped)
        await model.load()
        model.change(first) { $0.category = "Foot" }
        await model.save()
        #expect(model.failure == "\(long) \(mounted) " + HoldEditorText.changedMeanwhile(stale: 1, clashes: 0))
    }
}

import Foundation
import Synchronization
import Testing
@testable import Blocwerk

@MainActor
struct HoldEditorTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    private let panel = UUID(uuidString: "7A000000-0000-4000-8000-0000000000A1")!
    private let first = UUID(uuidString: "7A000000-0000-4000-8000-000000000001")!
    private let second = UUID(uuidString: "7A000000-0000-4000-8000-000000000002")!

    private func hold(_ id: UUID, x: Double) -> PanelHold {
        PanelHold(id: id, x: x, y: 0.5, radius: 0.02, shapePoints: nil, color: "blue", hasProposedColor: true,
                  category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false)
    }

    private func model(save: @escaping @Sendable (PanelHoldBatch) -> PanelHoldOutcome) -> HoldEditorModel {
        let loaded = [hold(first, x: 0.2), hold(second, x: 0.6)]
        return HoldEditorModel(panelId: panel, source: PanelHoldSource(load: { _ in loaded }, save: { save($1) }))
    }

    @Test func theBatchSendsOnlyWhatChanged() async {
        let model = model { _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }
        await model.load()
        #expect(!model.hasChanges)
        model.change(first) { $0.category = "Foot" }
        model.toggleMarked(second)
        model.add(x: 0.4, y: 0.4)
        let added = model.selectedId!
        let batch = model.batch
        #expect(batch.added.map(\.clientId) == [added])
        #expect(batch.updated.map(\.id) == [first])
        #expect(batch.updated.first?.colorStillProposed == true)
        #expect(batch.markedChanged == [second])
        model.delete(second)
        #expect(model.batch.markedChanged.isEmpty)
        #expect(model.batch.deleted == [second])
        model.delete(added)
        #expect(model.batch.added.isEmpty)
    }

    @Test func theBodyIsTheServersShape() throws {
        let clientId = UUID(uuidString: "7A000000-0000-4000-8000-0000000000C1")!
        let batch = PanelHoldBatch(
            added: [EditedHold(clientId: clientId, x: 0.2, y: 0.3).asAdd], updated: [], markedChanged: [first], deleted: [second])
        let json = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(batch)) as? [String: Any])
        let add = try #require((json["added"] as? [[String: Any]])?.first)
        #expect(add["clientId"] as? String == "7a000000-0000-4000-8000-0000000000c1")
        #expect(add["category"] as? String == "Hand")
        #expect(add["color"] is NSNull)
        #expect(json["markedChanged"] as? [String] == ["7a000000-0000-4000-8000-000000000001"])
        #expect(json["deleted"] as? [String] == ["7a000000-0000-4000-8000-000000000002"])
    }

    @Test func aStoppedSaveKeepsWhatWasSavedAndResendsTheRest() async throws {
        let sent = Mutex<[PanelHoldBatch]>([])
        let saved = UUID(uuidString: "7A000000-0000-4000-8000-0000000000F1")!
        // The instance keeps the added hold once it is saved, as a read after the stop shows.
        let stored = Mutex([hold(first, x: 0.2), hold(second, x: 0.6)])
        let model = HoldEditorModel(panelId: panel, source: PanelHoldSource(
            load: { _ in stored.withLock { $0 } },
            save: { _, batch in
                sent.withLock { $0.append(batch) }
                guard let added = batch.added.first, sent.withLock({ $0.count }) == 1 else {
                    return .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: []))
                }
                let kept = PanelHold(id: saved, x: added.x, y: added.y, radius: added.radius, shapePoints: nil, color: nil,
                                     hasProposedColor: false, category: added.category, material: nil, handType: nil,
                                     isOnKickboard: false, needsReview: false, isVirtual: false)
                stored.withLock { $0.append(kept) }
                return .stopped(PanelHoldStopped(message: "Hold not found", saved: PanelHoldProgress(savedIds: [WallPaths.id(added.clientId): saved])))
            }))
        await model.load()
        model.add(x: 0.4, y: 0.4)
        model.change(first) { $0.x = 0.25 }
        await model.save()
        #expect(model.failure == "Hold not found")
        let retry = model.batch
        #expect(retry.added.isEmpty)
        #expect(retry.updated.map(\.id) == [first])
        #expect(model.holds.contains { $0.id == saved && !$0.isNew })
        await model.save()
        #expect(sent.withLock { $0.count } == 2)
        #expect(!model.hasChanges)
    }

    @Test func theRoutesAnswerSavedStoppedOrRefused() async throws {
        let stopped = #"{"message":"Only the wall's admins and moderators can edit holds.","saved":{"savedIds":{},"updated":[],"markedChanged":[],"deleted":[],"alreadyGone":[],"retired":[]}}"#
        let state = Mutex(0)
        let (session, base) = StubURLProtocol.session { _ in
            let call = state.withLock { $0 += 1; return $0 }
            switch call {
            case 1: return (200, Data(#"{"savedIds":{"7a000000-0000-4000-8000-0000000000c1":"7a000000-0000-4000-8000-0000000000f1"},"retired":[{"id":"7a000000-0000-4000-8000-0000000000b1","name":"Edge"}],"holds":[]}"#.utf8))
            case 2: return (403, Data(stopped.utf8))
            default: return (400, Data(#"{"message":"Each id may appear once in deleted."}"#.utf8))
            }
        }
        let client = APIClient(baseURL: base, session: session)
        guard case .saved(let saved) = try await client.savePanelHolds(wall, panelId: panel, PanelHoldBatch()) else {
            Issue.record("not saved")
            return
        }
        #expect(PanelHoldProgress(savedIds: saved.savedIds).savedId(of: UUID(uuidString: "7A000000-0000-4000-8000-0000000000C1")!) != nil)
        #expect(HoldEditorText.isSaved(HoldEditorText.saved(retired: [])))
        #expect(HoldEditorText.saved(retired: saved.retired) == "Hold changes saved. 1 boulder lost a hold and is historic now: Edge.")
        guard case .stopped(let refusal) = try await client.savePanelHolds(wall, panelId: panel, PanelHoldBatch()) else {
            Issue.record("not stopped")
            return
        }
        #expect(refusal.message.hasPrefix("Only the wall's admins"))
        await #expect(throws: APIError.rejected(message: "Each id may appear once in deleted.")) {
            _ = try await client.savePanelHolds(wall, panelId: panel, PanelHoldBatch())
        }
        #expect(StubURLProtocol.recorded(for: base).first?.url?.path()
            == "/api/v1/walls/5c97d764-de30-4729-876a-057113711c6a/panels/7a000000-0000-4000-8000-0000000000a1/holds/batch")
    }

    /// A retired boulder no longer counts for any hold it used.
    @Test func aSaveThatRetiresBouldersForgetsTheirNumber() async {
        for retires in [false, true] {
            let retired = retires ? [RetiredBoulder(id: UUID(), name: "Edge")] : []
            let model = model { _ in .saved(PanelHoldSaved(savedIds: [:], retired: retired, holds: [])) }
            await model.load()
            model.know(HoldUses(counts: [first: 1, second: 1], known: [first, second]))
            model.delete(second)
            await model.save()
            #expect(model.uses?.of(first) == (retires ? nil : 1))
        }
    }

    @Test func aTapPicksTheSmallestHoldUnderIt() async {
        let model = model { _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }
        await model.load()
        let viewport = StageViewport(photo: CGSize(width: 1000, height: 1000), view: CGSize(width: 1000, height: 1000))
        let hit = { (x: Double) in HoldHitTest.hold(at: CGPoint(x: x * 1000, y: 500), in: model.holds, viewport: viewport)?.id }
        #expect(hit(0.21) == first)
        #expect(hit(0.4) == nil)
    }

    @Test func aSendWithoutAnswerIsResentWithTheSameClientIds() async throws {
        let sent = Mutex<[PanelHoldBatch]>([])
        let failing = HoldEditorModel(panelId: panel, source: PanelHoldSource(
            load: { _ in [] },
            save: { _, batch in
                sent.withLock { $0.append(batch) }
                throw URLError(.networkConnectionLost)
            }))
        await failing.load()
        failing.add(x: 0.3, y: 0.3)
        await failing.save()
        await failing.save()
        let ids = sent.withLock { $0.map { $0.added.map(\.clientId) } }
        #expect(ids.count == 2)
        #expect(ids[0] == ids[1])
        #expect(failing.hasChanges)
    }

    @Test func aStoppedSaveTakesWhatTheInstanceKept() async throws {
        let reads = Mutex(0)
        let model = HoldEditorModel(panelId: panel, source: PanelHoldSource(
            load: { [first, second] _ in
                let read = reads.withLock { $0 += 1; return $0 }
                // The second read is after the stop: the instance stored a rounded position for the first hold.
                let x = read == 1 ? 0.2 : 0.3
                return [
                    PanelHold(id: first, x: x, y: 0.5, radius: 0.02, shapePoints: nil, color: "blue", hasProposedColor: false,
                              category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false),
                    PanelHold(id: second, x: 0.6, y: 0.5, radius: 0.02, shapePoints: nil, color: "blue", hasProposedColor: false,
                              category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false),
                ]
            },
            save: { [first] _, _ in
                .stopped(PanelHoldStopped(message: "Stopped", saved: PanelHoldProgress(updated: [first])))
            }))
        await model.load()
        model.change(first) { $0.x = 0.31 }
        model.change(second) { $0.category = "Foot" }
        await model.save()
        #expect(model.holds.first { $0.id == first }?.x == 0.3)
        #expect(model.batch.updated.map(\.id) == [second])
    }

    @Test func aPickedHoldGoneAfterTheReadIsUnpicked() async throws {
        let reads = Mutex(0)
        let model = HoldEditorModel(panelId: panel, source: PanelHoldSource(
            load: { [first, second] _ in
                let read = reads.withLock { $0 += 1; return $0 }
                let both = [first, second].map {
                    PanelHold(id: $0, x: 0.3, y: 0.5, radius: 0.02, shapePoints: nil, color: nil, hasProposedColor: false,
                              category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false)
                }
                return read == 1 ? both : [both[0]]
            },
            save: { _, _ in .stopped(PanelHoldStopped(message: "Stopped", saved: PanelHoldProgress())) }))
        await model.load()
        model.change(first) { $0.x = 0.4 }
        model.selectedId = second
        await model.save()
        #expect(model.selectedId == nil)
        #expect(model.selectionGone)
        #expect(HoldEditorText.message(for: APIError.status(404)).hasPrefix("This panel's holds cannot be edited from the app"))
    }

    @Test func aNewHoldStaysPickedUnderItsSavedId() async throws {
        let savedId = UUID(uuidString: "7A000000-0000-4000-8000-0000000000F2")!
        let model = HoldEditorModel(panelId: panel, source: PanelHoldSource(
            load: { _ in [] },
            save: { _, batch in
                let added = try #require(batch.added.first)
                let stored = PanelHold(id: savedId, x: added.x, y: added.y, radius: added.radius, shapePoints: nil, color: nil,
                                       hasProposedColor: false, category: added.category, material: nil, handType: nil,
                                       isOnKickboard: false, needsReview: false, isVirtual: false)
                return .saved(PanelHoldSaved(savedIds: [WallPaths.id(added.clientId): savedId], retired: [], holds: [stored]))
            }))
        await model.load()
        model.add(x: 0.3, y: 0.3)
        await model.save()
        #expect(model.selectedId == savedId)
        #expect(!model.selectionGone)
    }
}

import Foundation
import Testing
@testable import Blocwerk

/// What a hold sits on: shown, chosen on the photo, and saved.
@MainActor
struct HoldBaseTests {
    private let ids = HoldBaseInstance.ids

    private func session(_ instance: HoldBaseInstance) async -> HoldEditorSession {
        HoldEditorSession(model: await instance.model(), tools: nil)
    }

    private func json(_ batch: PanelHoldBatch, _ list: String) throws -> [String: Any] {
        let body = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(batch)) as? [String: Any])
        return try #require((body[list] as? [[String: Any]])?.first)
    }

    @Test func aTapOnThePhotoNamesTheBase_AndTheCardSaysIt() async throws {
        let instance = HoldBaseInstance(), session = await session(instance), model = session.model
        session.tap(ids[0], at: .zero)
        session.startBasePick()
        #expect(session.pickingBase?.id == ids[0])
        #expect(!session.beginDrag(at: .zero, onPicked: true), "the hold moves while its base is asked for")
        session.tap(nil, at: .zero)
        #expect(session.pickingBase != nil, "a tap beside every hold ended it")
        session.tap(ids[1], at: .zero)
        #expect(session.pickingBase == nil && model.selectedId == ids[0] && model.selected?.base == .on(ids[1]))
        let hold = try #require(model.selected)
        #expect(HoldEditorText.about(hold, uses: nil, isMarked: false, on: model.base(of: hold)) == "Sits on the red hold")
        let update = try json(model.batch, "updated")
        #expect(update["stackedOnHoldId"] as? String == WallPaths.id(ids[1]) && update["unstack"] == nil && update["x"] == nil)
        await model.save()
        #expect(instance.base(of: ids[0]) == ids[1] && !model.hasChanges && model.failure == nil)
        model.undo()
        #expect(!model.hasChanges)
    }

    @Test func aHoldThatSitsOnThePickedOneIsRefused() async {
        let session = await session(HoldBaseInstance(bases: [ids[1]: ids[0], ids[2]: ids[1]]))
        session.tap(ids[0], at: .zero)
        session.startBasePick()
        session.tap(ids[2], at: .zero)
        #expect(session.basePickRefusal == HoldEditorText.baseRefused && session.pickingBase != nil && !session.model.hasChanges)
        session.cancelBasePick()
        #expect(session.basePickRefusal == nil && session.pickingBase == nil)
    }

    @Test func anotherToolOrAnotherHoldEndsTheQuestion() async {
        let session = await session(HoldBaseInstance())
        session.tap(ids[0], at: .zero)
        session.startBasePick()
        session.choose(.shape)
        session.choose(.select)
        #expect(session.model.selectedId == ids[0] && session.pickingBase == nil)
        session.startBasePick()
        session.model.selectedId = ids[1]
        session.model.selectedId = ids[0]
        #expect(session.pickingBase == nil)
    }

    @Test func notOnAHoldIsSentAsUnstack() async throws {
        let instance = HoldBaseInstance(bases: [ids[0]: ids[1]]), model = await instance.model()
        #expect(!model.hasChanges && model.holds.first?.base == .on(ids[1]))
        model.change(ids[0]) { $0.base = .wall }
        let update = try json(model.batch, "updated")
        #expect(update["unstack"] as? Bool == true && update["stackedOnHoldId"] == nil)
        await model.save()
        #expect(instance.base(of: ids[0]) == nil && !model.hasChanges)
    }

    /// Without a choice nothing is sent, so the instance decides, and what it found is no unsaved change.
    @Test func aNewHoldIsUndecidedUntilSomebodySaysIt() async throws {
        let instance = HoldBaseInstance(), model = await instance.model()
        model.add(x: 0.8, y: 0.5)
        var add = try json(model.batch, "added")
        #expect(add["unstack"] == nil && add["stackedOnHoldId"] == nil)
        let id = try #require(model.selectedId)
        model.change(id) { $0.base = .wall }
        add = try json(model.batch, "added")
        #expect(add["unstack"] as? Bool == true)
        model.undo()
        let hold = try #require(model.selected)
        #expect(HoldEditorText.base(hold, lower: nil) == "Decided when you save")
        var stored = hold.saved(as: ids[2])
        stored.base = .on(ids[1])
        stored.revision = 0
        #expect(hold.completing(stored, sent: SentAdd(hold)).hold == stored)
        await model.save()
        #expect(instance.batches.withLock { $0.count } == 1 && !model.hasChanges)
    }

    /// A new hold on a new hold, and a saved one on the upper: on an instance that takes a base with an added hold and on an
    /// older one, which gets it as an update.
    @Test(arguments: [true, false])
    func newHoldsSitOnEachOther(takesBase: Bool) async throws {
        let instance = HoldBaseInstance(takesBaseWithAdd: takesBase), model = await instance.model()
        model.add(x: 0.7, y: 0.5, look: NewHoldLook(radius: 0.08))
        let lower = try #require(model.selectedId)
        model.add(x: 0.8, y: 0.5)
        let upper = try #require(model.selectedId)
        model.change(upper) { $0.base = .on(lower) }
        model.change(ids[0]) { $0.base = .on(upper) }
        await model.save()
        #expect(model.failure == nil && !model.hasChanges)
        #expect(instance.batches.withLock { $0.count } == (takesBase ? 1 : 2))
        let stored = instance.stored
        let savedLower = try #require(stored.first { $0.radius == 0.08 }), savedUpper = try #require(stored.first { $0.x == 0.8 })
        #expect(savedUpper.stackedOnHoldId == savedLower.id && instance.base(of: ids[0]) == savedUpper.id)
    }

    /// The answer did not arrive, and the same is sent again: nothing is left over, and nobody else is made out of it.
    @Test func aLostAnswerIsNoChange() async throws {
        let instance = HoldBaseInstance(), model = await instance.model()
        model.add(x: 0.8, y: 0.5)
        let added = try #require(model.selectedId)
        model.change(added) { $0.base = .on(ids[1]) }
        model.change(ids[0]) { $0.base = .on(added) }
        instance.losesAnswer.withLock { $0 = true }
        await model.save()
        #expect(model.failure != nil && model.hasChanges)
        instance.losesAnswer.withLock { $0 = false }
        await model.save()
        #expect(model.failure == nil && !model.hasChanges && instance.stored.count == 4)
    }

    /// Somebody removed the base meanwhile: the rest is saved, and the reader is told that this change is gone.
    @Test(arguments: [true, false])
    func aBaseThatIsGoneIsTold(isNew: Bool) async throws {
        let instance = HoldBaseInstance(), model = await instance.model()
        if isNew {
            model.add(x: 0.8, y: 0.5)
        }
        let upper = isNew ? try #require(model.selectedId) : ids[0]
        model.change(upper) { $0.base = .on(ids[1]) }
        instance.remove(ids[1])
        await model.save()
        #expect(model.failure == HoldEditorText.baseGone && !model.hasChanges)
        #expect(model.holds.count == (isNew ? 3 : 2) && model.holds.allSatisfy { $0.base == .wall })
    }

    /// The instance takes the updates one by one and refuses a loop, whichever of the holds comes first in the list.
    @Test(arguments: [[0, 1, 2], [2, 1, 0], [1, 2, 0]])
    func aPileTurnedAroundIsSavedAtOnce(order: [Int]) async {
        let pile = order.map { ids[$0] }
        let instance = HoldBaseInstance(bases: [pile[0]: pile[1], pile[1]: pile[2]]), model = await instance.model()
        model.change(pile[0]) { $0.base = .wall }
        model.change(pile[1]) { $0.base = .on(pile[0]) }
        model.change(pile[2]) { $0.base = .on(pile[1]) }
        await model.save()
        #expect(model.failure == nil && !model.hasChanges && instance.batches.withLock { $0.count } == 1)
        #expect(instance.base(of: pile[0]) == nil && instance.base(of: pile[1]) == pile[0] && instance.base(of: pile[2]) == pile[1])
    }

    @Test func whatWasPutOnARemovedHoldIsOnTheWall() async throws {
        let instance = HoldBaseInstance(bases: [ids[2]: ids[1]]), model = await instance.model()
        model.change(ids[0]) { $0.base = .on(ids[1]) }
        model.delete(ids[1])
        #expect(model.holds.first { $0.id == ids[0] }?.base == .wall && model.batch.updated.isEmpty)
        await model.save()
        #expect(model.failure == nil && !model.hasChanges && instance.base(of: ids[2]) == nil)
    }
}

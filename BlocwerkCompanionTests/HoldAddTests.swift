import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// An added hold's name, kickboard and smooth outline, on an instance that takes them with the add and on one that does not.
@MainActor
struct HoldAddTests {
    private nonisolated static let saved = UUID(uuidString: "7A000000-0000-4000-8000-0000000000F3")!
    private static let control = [(-0.05, -0.05), (0.05, -0.05), (0.05, 0.05), (-0.05, 0.05)].map { DocumentPoint(dx: $0.0, dy: $0.1) }

    /// How the instance answers the batches: an add is stored, whole or without what an older one leaves out.
    private struct Instance {
        var takesAll = false
        /// The answer to the add says that a later step of the batch failed.
        var stopsAfterAdd = false
        var losesUpdates = false
        var isReadOnce = false
        /// The first add is stored, but its answer does not arrive; another send of it is answered with what was stored.
        var losesFirstAnswer = false
        /// Someone else's change to the hold before it is sent again.
        var colorMeanwhile: String?
    }

    private nonisolated static func stored(_ add: PanelHoldAdd, whole: Bool) -> PanelHold {
        PanelHold(
            id: saved, x: add.x, y: add.y, radius: add.radius, shapePoints: add.shapePoints, color: add.color,
            hasProposedColor: false, category: add.category, material: add.material, handType: add.handType,
            isOnKickboard: whole && add.isOnKickboard, needsReview: false, isVirtual: false, revision: 0,
            shapeControlPoints: whole ? add.shapeControlPoints : nil, name: whole ? add.name : nil)
    }

    private nonisolated static func recoloured(_ hold: PanelHold, _ color: String) -> PanelHold {
        PanelHold(
            id: hold.id, x: hold.x, y: hold.y, radius: hold.radius, shapePoints: hold.shapePoints, color: color,
            hasProposedColor: false, category: hold.category, material: hold.material, handType: hold.handType,
            isOnKickboard: hold.isOnKickboard, needsReview: false, isVirtual: false, revision: 1,
            shapeControlPoints: hold.shapeControlPoints, name: hold.name)
    }

    private func model(_ instance: Instance, sent: Sent) async -> HoldEditorModel {
        let kept = Mutex<[PanelHold]>([]), reads = Mutex(0)
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in
                if reads.withLock({ $0 += 1; return $0 }) > 1, instance.isReadOnce {
                    throw URLError(.networkConnectionLost)
                }
                return kept.withLock { $0 }
            },
            save: { _, batch in
                sent.batches.withLock { $0.append(batch) }
                if let add = batch.added.first {
                    let isFirst = kept.withLock { holds in
                        guard holds.isEmpty else {
                            return false
                        }
                        holds = [Self.stored(add, whole: instance.takesAll)]
                        return true
                    }
                    if instance.losesFirstAnswer, isFirst {
                        if let color = instance.colorMeanwhile {
                            kept.withLock { $0[0] = Self.recoloured($0[0], color) }
                        }
                        throw URLError(.networkConnectionLost)
                    }
                    let ids = [WallPaths.id(add.clientId): Self.saved]
                    return instance.stopsAfterAdd
                        ? .stopped(PanelHoldStopped(message: "Stopped", saved: PanelHoldProgress(savedIds: ids)))
                        : .saved(PanelHoldSaved(savedIds: ids, retired: [], holds: kept.withLock { $0 }))
                }
                if instance.losesUpdates {
                    throw URLError(.networkConnectionLost)
                }
                kept.withLock { holds in
                    for update in batch.updated {
                        holds[0].name = update.name ?? holds[0].name
                    }
                }
                return .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: kept.withLock { $0 }))
            }))
        await model.load()
        model.add(x: 0.4, y: 0.4)
        if let id = model.selectedId {
            model.change(id) {
                $0.name = "Big Lip"
                $0.isOnKickboard = true
                $0.outline = HoldShape(through: Self.control)
            }
        }
        return model
    }

    @Test func anInstanceThatTakesAllIsAskedOnce() async throws {
        let sent = Sent(), model = await model(Instance(takesAll: true), sent: sent)
        await model.save()
        let batches = sent.batches.withLock { $0 }
        #expect(batches.count == 1 && !model.hasChanges && model.failure == nil)
        #expect(model.selected?.name == "Big Lip" && model.selected?.outline.isSmooth == true)
        let json = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(batches[0])) as? [String: Any])
        let add = try #require((json["added"] as? [[String: Any]])?.first)
        #expect(add["name"] as? String == "Big Lip" && add["isOnKickboard"] as? Bool == true)
        #expect((add["shapeControlPoints"] as? [Any])?.count == 4)
    }

    @Test func anOlderInstanceGetsTheRestAsAnUpdate() async throws {
        let sent = Sent(), model = await model(Instance(), sent: sent)
        await model.save()
        let batches = sent.batches.withLock { $0 }
        #expect(batches.count == 2 && batches[1].added.isEmpty)
        let update = try #require(batches[1].updated.first)
        #expect(update.id == Self.saved && update.keepAbsent && update.expectedRevision == 0)
        #expect(update.name == .some("Big Lip") && update.isOnKickboard == true && update.outline?.control == Self.control)
        #expect(update.geometry == nil && update.color == nil && update.category == nil)
        #expect(model.failure == nil && model.notice.map(HoldEditorText.isSaved) == true)
    }

    @Test func aPlainHoldIsSentOnce() async {
        let sent = Sent(), model = await model(Instance(), sent: sent)
        model.undo()
        await model.save()
        #expect(sent.batches.withLock { $0.count } == 1 && !model.hasChanges)
    }

    /// The second save fails, or the first one stopped after the add: nothing is lost, the rest is still to be saved.
    @Test func whatIsMissingStaysAnUnsavedChange() async {
        for instance in [Instance(losesUpdates: true), Instance(stopsAfterAdd: true), Instance(stopsAfterAdd: true, isReadOnce: true)] {
            let sent = Sent(), model = await model(instance, sent: sent)
            await model.save()
            #expect(model.failure != nil && model.selectedId == Self.saved)
            #expect(model.selected?.name == "Big Lip" && model.selected?.outline.isSmooth == true)
            #expect(model.batch.added.isEmpty && model.batch.updated.first?.name == .some("Big Lip"))
        }
    }

    /// The add was stored but its answer lost, and the hold is changed before it is sent again: the instance answers with
    /// what it stored first, and the changes since go out as an update.
    @Test func aChangeAfterALostAnswerIsNotLost() async throws {
        for instance in [Instance(takesAll: true, losesFirstAnswer: true), Instance(losesFirstAnswer: true)] {
            let sent = Sent(), model = await model(instance, sent: sent)
            await model.save()
            #expect(model.failure != nil && model.batch.added.count == 1)
            let id = try #require(model.selectedId)
            model.change(id) {
                $0.x = 0.6
                $0.color = "green"
                $0.name = "Small Lip"
                $0.outline = .circle
            }
            await model.save()
            let update = try #require(sent.batches.withLock { $0.last?.updated.first })
            #expect(update.geometry?.x == 0.6 && update.color == .some("green") && update.name == .some("Small Lip"))
            #expect(update.outline == .circle && update.category == nil && update.material == nil && update.handType == nil)
            #expect(sent.batches.withLock { $0.count } == 3 && model.failure == nil)
        }
    }

    /// Which of the forms sent before is stored is not known; at revision 0 it is one of them and nobody else's change.
    @Test func aChangeTakenBackAfterTwoSendsIsSentToo() throws {
        let first = EditedHold(x: 0.4, y: 0.4)
        var second = first
        second.color = "green"
        var sent = SentAdd(first)
        sent.send(second)
        sent.send(first)
        var stored = second.saved(as: Self.saved)
        stored.revision = 0
        let (hold, clashed) = first.completing(stored, sent: sent)
        #expect(hold.color == nil && hold.id == Self.saved && hold.revision == 0 && !clashed)
    }

    /// An older instance dropped the name and the smooth outline, and someone else changed another field since.
    @Test func whatAnOlderInstanceDroppedIsNobodysChange() throws {
        var first = EditedHold(x: 0.4, y: 0.4)
        first.name = "Big Lip"
        first.outline = HoldShape(through: Self.control)
        var now = first
        now.name = "Small Lip"
        now.outline = .circle
        var sent = SentAdd(first)
        sent.send(now)
        var stored = first.bare.saved(as: Self.saved)
        stored.revision = 1
        stored.color = "red"
        let (hold, clashed) = now.completing(stored, sent: sent)
        #expect(hold.name == "Small Lip" && hold.outline == .circle && hold.color == "red" && !clashed)
    }

    @Test func aLostAnswerWithoutAChangeNeedsNoUpdate() async {
        let sent = Sent(), model = await model(Instance(takesAll: true, losesFirstAnswer: true), sent: sent)
        await model.save()
        await model.save()
        #expect(sent.batches.withLock { $0.count } == 2 && !model.hasChanges && model.failure == nil)
    }

    @Test func afterALostAnswerSomeoneElsesChangeStays() async throws {
        let sent = Sent()
        let model = await model(Instance(takesAll: true, losesFirstAnswer: true, colorMeanwhile: "red"), sent: sent)
        await model.save()
        let id = try #require(model.selectedId)
        model.change(id) {
            $0.color = "green"
            $0.category = "Foot"
        }
        await model.save()
        let update = try #require(sent.batches.withLock { $0.last?.updated.first })
        #expect(update.category == "Foot" && update.color == nil && update.expectedRevision == 1)
        #expect(model.failure == HoldEditorText.changedMeanwhile(stale: 0, clashes: 1))
    }

    @Test func aClashIsToldAfterAStopToo() async throws {
        let instance = Instance(takesAll: true, stopsAfterAdd: true, losesFirstAnswer: true, colorMeanwhile: "red")
        let sent = Sent(), model = await model(instance, sent: sent)
        await model.save()
        let id = try #require(model.selectedId)
        model.change(id) { $0.color = "green" }
        await model.save()
        #expect(model.selected?.color == "red")
        #expect(model.failure == "Stopped " + HoldEditorText.changedMeanwhile(stale: 0, clashes: 1))
    }
}

private final class Sent: Sendable {
    let batches = Mutex<[PanelHoldBatch]>([])
}

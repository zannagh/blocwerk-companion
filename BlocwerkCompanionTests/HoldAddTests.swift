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
    }

    private nonisolated static func stored(_ add: PanelHoldAdd, whole: Bool) -> PanelHold {
        PanelHold(
            id: saved, x: add.x, y: add.y, radius: add.radius, shapePoints: add.shapePoints, color: add.color,
            hasProposedColor: false, category: add.category, material: add.material, handType: add.handType,
            isOnKickboard: whole && add.isOnKickboard, needsReview: false, isVirtual: false, revision: 0,
            shapeControlPoints: whole ? add.shapeControlPoints : nil, name: whole ? add.name : nil)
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
                    kept.withLock { $0 = [Self.stored(add, whole: instance.takesAll)] }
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
}

private final class Sent: Sendable {
    let batches = Mutex<[PanelHoldBatch]>([])
}

import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// A saved hold's update was stored, but its answer never came, and the hold is changed again before the next save.
@MainActor
struct HoldUpdateLostAnswerTests {
    private nonisolated static let id = UUID(uuidString: "7A000000-0000-4000-8000-000000000001")!

    /// Stores updates as the instance does: a changed hold gets the next revision, and an update on an older one is stale
    /// when it would change something.
    private final class Instance: Sendable {
        let hold = Mutex(EditedHold(HoldUpdateLostAnswerTests.hold()))
        let batches = Mutex<[PanelHoldBatch]>([])
        /// What becomes of the next saves; after these every one is answered.
        let losses: Mutex<[Loss]>

        enum Loss {
            case answer, request, refused
        }

        init(_ losses: [Loss]) {
            self.losses = Mutex(losses)
        }

        func save(_ batch: PanelHoldBatch) throws -> PanelHoldOutcome {
            batches.withLock { $0.append(batch) }
            let loss = losses.withLock { $0.isEmpty ? nil : $0.removeFirst() }
            if loss == .request {
                throw URLError(.notConnectedToInternet)
            }
            if loss == .refused {
                throw APIError.rejected(message: "No")
            }
            let isStale = hold.withLock { hold in
                guard let update = batch.updated.first else {
                    return false
                }
                var next = hold
                next.color = update.color ?? hold.color
                next.category = update.category ?? hold.category
                next.name = update.name ?? hold.name
                guard next != hold else {
                    return false
                }
                guard update.expectedRevision == hold.revision else {
                    return true
                }
                next.revision = (hold.revision ?? 0) + 1
                hold = next
                return false
            }
            if loss == .answer {
                throw URLError(.networkConnectionLost)
            }
            return isStale
                ? .stopped(PanelHoldStopped(message: "Changed", saved: PanelHoldProgress(stale: [HoldUpdateLostAnswerTests.id]), current: [stored]))
                : .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [stored]))
        }

        var stored: PanelHold {
            hold.withLock { HoldUpdateLostAnswerTests.hold(color: $0.color, category: $0.category, name: $0.name, revision: $0.revision ?? 0) }
        }
    }

    private nonisolated static func hold(
        color: String? = "blue", category: String = "Hand", name: String? = nil, revision: Int = 3
    ) -> PanelHold {
        PanelHold(
            id: id, x: 0.2, y: 0.5, radius: 0.02, shapePoints: nil, color: color, hasProposedColor: false, category: category,
            material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false, revision: revision, name: name)
    }

    private func model(_ instance: Instance) async -> HoldEditorModel {
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in [instance.stored] }, save: { _, batch in try instance.save(batch) }))
        await model.load()
        return model
    }

    @Test func theSameFieldChangedAgainIsSavedAtOnce() async {
        let instance = Instance([.answer]), model = await model(instance)
        model.change(Self.id) { $0.color = "red" }
        await model.save()
        #expect(model.failure != nil && model.hasChanges)
        model.change(Self.id) { $0.color = "green" }
        await model.save()
        #expect(instance.stored.color == "green" && instance.stored.revision == 5)
        #expect(instance.batches.withLock { $0.count } == 3)
        #expect(model.failure == nil && !model.hasChanges && model.notice.map(HoldEditorText.isSaved) == true)
    }

    /// Back to what was read: the instance has the other value, so there is something to save.
    @Test func aChangeTakenBackIsSavedToo() async {
        for loss in [Instance.Loss.answer, .request] {
            let instance = Instance([loss]), model = await model(instance)
            model.change(Self.id) { $0.color = "red" }
            await model.save()
            model.change(Self.id) { $0.color = "blue" }
            #expect(model.hasChanges)
            await model.save()
            #expect(instance.stored.color == "blue" && model.failure == nil && !model.hasChanges)
        }
    }

    @Test func twoLostAnswersAreBothOurs() async {
        let instance = Instance([.request, .answer]), model = await model(instance)
        for color in ["red", "green", "yellow"] {
            model.change(Self.id) { $0.color = color }
            await model.save()
        }
        #expect(instance.stored.color == "yellow" && model.failure == nil && !model.hasChanges)
    }

    @Test func someoneElsesChangeIsStillKeptAndTold() async {
        let instance = Instance([.answer]), model = await model(instance)
        model.change(Self.id) { $0.color = "red" }
        await model.save()
        instance.hold.withLock {
            $0.color = "black"
            $0.revision = 5
        }
        model.change(Self.id) { $0.color = "green" }
        await model.save()
        #expect(instance.stored.color == "black" && model.holds.first?.color == "black")
        #expect(model.failure == HoldEditorText.changedMeanwhile(stale: 1, clashes: 1))
    }

    /// Someone else changed another field: ours is not taken for theirs, but the user is told before it is sent.
    @Test func someoneElsesOtherFieldStaysBesideOurs() async {
        let instance = Instance([.answer]), model = await model(instance)
        model.change(Self.id) { $0.color = "red" }
        await model.save()
        instance.hold.withLock {
            $0.category = "Foot"
            $0.revision = 5
        }
        model.change(Self.id) { $0.color = "green" }
        await model.save()
        #expect(model.failure == HoldEditorText.changedMeanwhile(stale: 1, clashes: 0))
        await model.save()
        #expect(instance.stored.color == "green" && instance.stored.category == "Foot" && model.failure == nil)
    }

    /// What was read again is what the instance has: nothing sent before is open any more.
    @Test func readingAgainSettlesIt() async {
        let instance = Instance([.answer]), model = await model(instance)
        model.change(Self.id) { $0.color = "red" }
        await model.save()
        instance.hold.withLock { $0.color = "blue" }
        await model.load()
        #expect(model.holds.first?.color == "blue" && !model.hasChanges)
    }

    @Test func aRefusedOrDiscardedChangeLeavesNothingToSave() async {
        let refusing = Instance([.refused]), refused = await model(refusing)
        refused.change(Self.id) { $0.color = "red" }
        await refused.save()
        refused.change(Self.id) { $0.color = "blue" }
        #expect(!refused.hasChanges)
        let losing = Instance([.answer]), discarded = await model(losing)
        discarded.change(Self.id) { $0.color = "red" }
        await discarded.save()
        discarded.discard()
        #expect(!discarded.hasChanges)
    }
}

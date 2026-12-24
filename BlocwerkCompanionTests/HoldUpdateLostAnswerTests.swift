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
        let isOffline = Mutex(false)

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
                next.colorStillProposed = update.color == nil ? hold.colorStillProposed : update.colorStillProposed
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

        func load() throws -> [PanelHold] {
            if isOffline.withLock({ $0 }) {
                throw URLError(.notConnectedToInternet)
            }
            return [stored]
        }

        var stored: PanelHold {
            hold.withLock {
                HoldUpdateLostAnswerTests.hold(
                    color: $0.color, isProposed: $0.colorStillProposed, category: $0.category, name: $0.name, revision: $0.revision ?? 0)
            }
        }
    }

    private nonisolated static func hold(
        color: String? = "blue", isProposed: Bool = false, category: String = "Hand", name: String? = nil, revision: Int = 3
    ) -> PanelHold {
        PanelHold(
            id: id, x: 0.2, y: 0.5, radius: 0.02, shapePoints: nil, color: color, hasProposedColor: isProposed, category: category,
            material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false, revision: revision, name: name)
    }

    private func model(_ instance: Instance) async -> HoldEditorModel {
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in try instance.load() }, save: { _, batch in try instance.save(batch) }))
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

    /// "Keep" changes only whether the colour is proposed. Someone else changed another field meanwhile.
    @Test func aKeptColourIsStoredWhicheverWayTheSaveWasLost() async {
        for loss in [Instance.Loss.answer, .request] {
            let instance = Instance([loss])
            instance.hold.withLock { $0.colorStillProposed = true }
            let model = await model(instance)
            model.change(Self.id) { $0.colorStillProposed = false }
            await model.save()
            instance.hold.withLock {
                $0.category = "Foot"
                $0.revision = ($0.revision ?? 0) + 1
            }
            await model.save()
            await model.save()
            #expect(instance.stored.color == "blue" && !instance.stored.hasProposedColor && instance.stored.category == "Foot")
            #expect(!model.hasChanges && model.holds.first?.colorStillProposed == false)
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

    /// The value is as it was read, but the revision says that our save and one more came: theirs stays.
    @Test func aFieldSetBackBySomeoneElseStaysAndIsTold() async {
        let instance = Instance([.answer]), model = await model(instance)
        model.change(Self.id) { $0.color = "red" }
        await model.save()
        instance.hold.withLock {
            $0.color = "blue"
            $0.revision = 5
        }
        model.change(Self.id) { $0.color = "green" }
        await model.save()
        #expect(instance.stored.color == "blue" && model.holds.first?.color == "blue")
        #expect(model.failure == HoldEditorText.changedMeanwhile(stale: 1, clashes: 1))
    }

    /// Only saved again, without an edit between: where the revision says that others were there and the value is as it was
    /// read, theirs is kept, and never without a word. The same whether our save came or not: it cannot be told apart.
    @Test func savedAgainWithoutAnEditIsToldWhenTheirsIsKept() async {
        for loss in [Instance.Loss.answer, .request] {
            let instance = Instance([loss]), model = await model(instance)
            model.change(Self.id) { $0.color = "red" }
            await model.save()
            instance.hold.withLock {
                $0.color = "blue"
                $0.category = "Foot"
                $0.revision = 5
            }
            await model.save()
            #expect(model.holds.first?.color == "blue" && model.holds.first?.category == "Foot" && !model.hasChanges)
            #expect(model.failure == HoldEditorText.changedMeanwhile(stale: 1, clashes: 1))
        }
    }

    /// Saved again while only one revision came in between: nobody can have put it back, so the change goes out.
    @Test func savedAgainAfterASaveThatNeverCameKeepsTheChange() async {
        let instance = Instance([.request]), model = await model(instance)
        model.change(Self.id) { $0.color = "red" }
        await model.save()
        instance.hold.withLock {
            $0.category = "Foot"
            $0.revision = 4
        }
        await model.save()
        #expect(model.hasChanges && model.failure == HoldEditorText.changedMeanwhile(stale: 1, clashes: 0))
        await model.save()
        #expect(instance.stored.color == "red" && instance.stored.category == "Foot")
    }

    /// Our save never came, and someone else changed something else once: the revision leaves no room for our save beside it.
    @Test func aSaveThatNeverCameDoesNotCostTheChange() async {
        let instance = Instance([.request]), model = await model(instance)
        model.change(Self.id) { $0.color = "red" }
        await model.save()
        instance.hold.withLock {
            $0.category = "Foot"
            $0.revision = 4
        }
        model.change(Self.id) { $0.color = "green" }
        await model.save()
        #expect(model.failure == HoldEditorText.changedMeanwhile(stale: 1, clashes: 0))
        await model.save()
        #expect(instance.stored.color == "green" && instance.stored.category == "Foot" && model.failure == nil)
    }

    @Test func aMarkForReviewMakesRoomForOneMoreRevision() {
        let read = EditedHold(Self.hold())
        var form = read, now = read
        form.color = "red"
        for (revision, isMarked, isTheirs) in [(4, false, false), (5, false, true), (5, true, false), (6, true, true)] {
            now.revision = revision
            var sent = UnansweredHold()
            sent.add(form, isMarked: isMarked)
            #expect(sent.accounted(read, for: now).color == (isTheirs ? "red" : "blue"), "\(revision) \(isMarked)")
        }
    }

    @Test func discardAfterALostAnswerReadsAgain() async {
        let instance = Instance([.answer]), model = await model(instance)
        model.change(Self.id) { $0.color = "red" }
        await model.save()
        instance.isOffline.withLock { $0 = true }
        model.discard()
        #expect(model.needsReading && !model.hasChanges && model.holds.first?.color == "blue")
        await model.readAgain()
        #expect(model.needsReading && model.failure == HoldEditorText.mayHaveArrived)
        instance.isOffline.withLock { $0 = false }
        await model.readAgain()
        #expect(!model.needsReading && model.failure == nil && !model.hasChanges && model.holds.first?.color == "red")
    }

    @Test func discardReadsAgainOnlyAfterALostAnswer() async {
        for losses in [[], [Instance.Loss.refused]] {
            let model = await model(Instance(losses))
            model.change(Self.id) { $0.color = "red" }
            if !losses.isEmpty {
                await model.save()
            }
            model.discard()
            #expect(!model.needsReading)
        }
    }

    @Test func readingAgainWaitsForACutOrAJoin() async {
        let instance = Instance([.answer]), model = await model(instance)
        model.change(Self.id) { $0.color = "red" }
        await model.save()
        model.discard()
        await model.readAgain { true }
        #expect(model.needsReading && model.holds.first?.color == "blue")
        await model.readAgain { false }
        #expect(!model.needsReading && model.holds.first?.color == "red")
    }

    /// Edited again before the panel could be read: the edit is left alone, and the discarded value is not put back over
    /// what the instance has, nor taken for somebody else's.
    @Test func anEditAfterTheDiscardGoesOnTopOfWhatIsStored() async {
        let instance = Instance([.answer]), model = await model(instance)
        model.change(Self.id) { $0.color = "red" }
        await model.save()
        model.discard()
        model.change(Self.id) { $0.category = "Foot" }
        await model.readAgain()
        #expect(model.hasChanges && model.needsReading)
        await model.save()
        #expect(instance.stored.color == "red" && instance.stored.category == "Foot")
        #expect(model.failure == nil && !model.needsReading && !model.hasChanges)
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

import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// Somebody else removed a hold that is changed here: the other changes are saved all the same.
@MainActor
struct HoldGoneTests {
    private nonisolated static let ids = (1...4).map { UUID(uuidString: "7A000000-0000-4000-8000-00000000000\($0)")! }

    /// Refuses a batch that names a hold it does not have, as the instance does.
    private final class Instance: Sendable {
        let holds = Mutex(HoldGoneTests.ids.map { EditedHold(HoldGoneTests.hold($0)) })
        let batches = Mutex<[PanelHoldBatch]>([])
        let isOffline = Mutex(false)
        let reads = Mutex(0)
        let refusal = Mutex<APIError?>(nil)
        /// The hold goes while the batch is saved: before that, nothing is refused.
        let goesMeanwhile = Mutex<UUID?>(nil)

        func remove(_ id: UUID) {
            holds.withLock { $0.removeAll { $0.id == id } }
        }

        func save(_ batch: PanelHoldBatch) throws -> PanelHoldOutcome {
            batches.withLock { $0.append(batch) }
            if let refusal = refusal.withLock({ $0 }) {
                throw refusal
            }
            if let id = goesMeanwhile.withLock({ $0.take() }) {
                remove(id)
                return .stopped(PanelHoldStopped(message: "Load the panel's holds again.", saved: PanelHoldProgress()))
            }
            let live = Set(stored.map(\.id))
            guard Set(batch.updated.map(\.id) + batch.markedChanged).isSubset(of: live) else {
                throw APIError.rejected(message: "Every id must be a live hold.")
            }
            holds.withLock { holds in
                for update in batch.updated {
                    let index = holds.firstIndex { $0.id == update.id }!
                    holds[index].color = update.color ?? holds[index].color
                    holds[index].revision = (holds[index].revision ?? 0) + 1
                }
            }
            return .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: stored))
        }

        func load() throws -> [PanelHold] {
            reads.withLock { $0 += 1 }
            guard !isOffline.withLock({ $0 }) else {
                throw URLError(.notConnectedToInternet)
            }
            return stored
        }

        var stored: [PanelHold] {
            holds.withLock { $0.map { HoldGoneTests.hold($0.id, color: $0.color, revision: $0.revision ?? 0) } }
        }
    }

    private nonisolated static func hold(_ id: UUID, color: String? = "blue", revision: Int = 3) -> PanelHold {
        PanelHold(
            id: id, x: 0.2, y: 0.5, radius: 0.02, shapePoints: nil, color: color, hasProposedColor: false, category: "Hand",
            material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false, revision: revision,
            name: id == ids[0] ? "Big one" : nil)
    }

    private func model(_ instance: Instance) async -> HoldEditorModel {
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in try instance.load() }, save: { _, batch in try instance.save(batch) }))
        await model.load()
        return model
    }

    @Test(arguments: [false, true])
    func theOtherChangesAreSavedAtOnce(meanwhile: Bool) async {
        let instance = Instance(), model = await model(instance)
        for id in Self.ids.dropLast() {
            model.change(id) { $0.color = "red" }
        }
        model.toggleMarked(Self.ids[1])
        model.selectedId = Self.ids[0]
        if meanwhile {
            instance.goesMeanwhile.withLock { $0 = Self.ids[0] }
        } else {
            instance.remove(Self.ids[0])
        }
        await model.save()
        #expect(instance.stored.map(\.color) == ["red", "red", "blue"])
        #expect(instance.batches.withLock { $0.count } == 2)
        #expect(!model.hasChanges && model.holds.count == 3 && model.selectedId == nil && model.isUsesOld)
        #expect(model.failure == "Big one was removed by someone else meanwhile, so your change to it is gone.")
        #expect(model.notice.map(HoldEditorText.isSaved) == true)
        #expect(!model.history.canUndo, "undo would bring the hold back")
    }

    @Test func withNothingLeftItIsOnlySaid() async {
        let instance = Instance(), model = await model(instance)
        model.toggleMarked(Self.ids[1])
        instance.remove(Self.ids[1])
        await model.save()
        #expect(!model.hasChanges && model.holds.count == 3 && instance.batches.withLock { $0.count } == 1)
        #expect(model.failure == HoldEditorText.gone([EditedHold(Self.hold(Self.ids[1]))]) && model.notice == nil)
        model.discard()
        #expect(model.holds.count == 3 && !model.needsReading)
    }

    /// The panel could not be read after the refusal: a discard reads it as soon as that works.
    @Test func discardWorksWhenThePanelCouldNotBeRead() async {
        let instance = Instance(), model = await model(instance)
        model.change(Self.ids[0]) { $0.color = "red" }
        instance.remove(Self.ids[0])
        instance.isOffline.withLock { $0 = true }
        await model.save()
        #expect(model.hasChanges && model.failure == "Every id must be a live hold. The holds could not be read again.")
        instance.isOffline.withLock { $0 = false }
        model.discard()
        #expect(model.needsReading)
        await model.readAgain()
        #expect(model.holds.count == 3 && !model.hasChanges && model.failure == nil)
    }

    @Test func aFailedSaveTakesAwayWhatTheOneBeforeSaid() async {
        let instance = Instance(), model = await model(instance)
        model.change(Self.ids[0]) { $0.color = "red" }
        await model.save()
        #expect(model.notice.map(HoldEditorText.isSaved) == true)
        instance.refusal.withLock { $0 = .status(500) }
        model.change(Self.ids[0]) { $0.color = "green" }
        await model.save()
        #expect(model.failure != nil && model.notice == nil && model.hasChanges)
    }

    @Test func afterTooManyRequestsThePanelIsNotReadAsWell() async {
        let instance = Instance(), model = await model(instance)
        instance.refusal.withLock { $0 = .rateLimited(retryAfter: 5) }
        model.change(Self.ids[0]) { $0.color = "red" }
        await model.save()
        #expect(instance.reads.withLock { $0 } == 1 && model.hasChanges)
        #expect(model.failure == HoldEditorText.message(for: APIError.rateLimited(retryAfter: 5)))
    }

    /// A hold goes while the batch is saved, and another one clashes: both in our words, without the instance's own.
    @Test func aRemovedHoldAndAClashAreToldInOurWords() async {
        let instance = Instance(), model = await model(instance)
        model.change(Self.ids[0]) { $0.color = "red" }
        model.change(Self.ids[1]) { $0.color = "red" }
        instance.holds.withLock {
            $0[1].color = "black"
            $0[1].revision = 4
        }
        instance.goesMeanwhile.withLock { $0 = Self.ids[0] }
        await model.save()
        #expect(model.failure == HoldEditorText.gone([EditedHold(Self.hold(Self.ids[0]))]) + " "
            + HoldEditorText.changedMeanwhile(stale: 0, clashes: 1))
        #expect(model.holds.first { $0.id == Self.ids[1] }?.color == "black")
    }

    @Test func itIsSaidWhichOnesWent() {
        var holds = Self.ids.map { EditedHold(Self.hold($0)) }
        #expect(HoldEditorText.gone([holds[1]]) == "1 hold without a name was removed by someone else meanwhile, so your change to it is gone.")
        holds[1].name = "Crimp"
        let text = HoldEditorText.gone(holds)
        #expect(text.hasPrefix("Big one, Crimp and 2 holds without a name were removed by someone else meanwhile"))
    }
}

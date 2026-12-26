import Foundation
import Testing
@testable import Blocwerk

/// The hold editor on a training photo's labels: what is read, what is sent, and never over somebody else's labels.
@MainActor
struct TrainingLabelSourceTests {
    /// A named hold with an outline, material and detection marks, and two plain ones.
    static var labels: FakeLabels {
        var labels = FakeLabels.detected(3)
        labels.holds[0].name = "Jug"
        labels.holds[0].material = "PU"
        labels.holds[0].volumeHint = true
        labels.holds[0].shape = [DocumentPoint(dx: -0.02, dy: -0.02), DocumentPoint(dx: 0.02, dy: 0), DocumentPoint(dx: 0, dy: 0.02)]
        return labels
    }

    private struct Opened {
        let service: FakeWallTrainingService
        let editing: TrainingHoldEditing
        @MainActor var model: HoldEditorModel { editing.session!.model }
        var id: UUID
        var stored: FakeLabels { service.state.withLock { $0.labels[id]! } }
        var reads: Int { service.state.withLock { $0.drafts } }
        var sent: [TrainingDraftSave] { service.state.withLock { $0.sent } }

        func bumpStamp() {
            service.state.withLock { $0.labels[id]?.stamp += 1 }
        }
    }

    private func open(_ labels: FakeLabels = labels) async -> Opened {
        let service = FakeWallTrainingService()
        let id = UUID()
        service.state.withLock { $0.labels[id] = labels }
        let editing = TrainingHoldEditing(projectId: id, service: service, store: UserDefaults(suiteName: UUID().uuidString)!)
        await editing.open()
        return Opened(service: service, editing: editing, id: id)
    }

    @Test func rule1TheStampComesOnlyFromTheOpeningReadAndTheSourceNeverReads() async {
        let opened = await open()
        opened.bumpStamp()
        await opened.model.load()
        #expect(opened.reads == 1 && opened.editing.holder?.stamp == 1)

        opened.model.change(opened.model.holds[0].id) { $0.x = 0.4 }
        await opened.model.save()
        #expect(opened.sent.map(\.stamp) == [1] && opened.reads == 1)
        #expect(opened.model.failure == TrainingText.savedMeanwhile && opened.model.hasChanges)
    }

    @Test func rule2TheAnswerIsTheReadAtOurStamp() async {
        let opened = await open()
        opened.model.change(opened.model.holds[1].id) { $0.color = "red" }
        await opened.model.save()
        #expect(opened.editing.holder?.stamp == 2 && opened.editing.holder?.holds == opened.stored.holds)
        #expect(!opened.model.hasChanges && opened.reads == 2)
    }

    @Test(arguments: [true, false])
    func rule2AnotherStampOrAFailedReadKeepsOurStampAndAppliesOurChanges(savedElsewhere: Bool) async {
        let opened = await open()
        opened.service.state.withLock {
            $0.savedElsewhereAfterSaves = savedElsewhere
            $0.failsDrafts = !savedElsewhere
        }
        let ids = opened.model.holds.map(\.id)
        opened.model.change(ids[1]) { $0.color = "red" }
        opened.model.delete(ids[2])
        await opened.model.save()

        #expect(opened.editing.holder?.stamp == 2 && !opened.model.hasChanges)
        #expect(Set(opened.model.holds.map(\.id)) == [ids[0], ids[1]])
        #expect(opened.editing.holder?.holds.first { $0.id == ids[1] }?.color == "red")
        #expect(opened.editing.holder?.unchecked == [ids[0]])
    }

    @Test func rule3AfterA409NothingIsSentUntilTheNewestAreLoaded() async {
        let opened = await open()
        opened.bumpStamp()
        opened.model.change(opened.model.holds[1].id) { $0.color = "red" }
        await opened.model.save()
        await opened.model.save()
        #expect(opened.sent.count == 1 && opened.editing.holder?.isStale == true)
        #expect(opened.model.failure == TrainingText.savedMeanwhile && opened.model.hasChanges)

        await opened.editing.loadNewest()
        #expect(opened.editing.holder?.stamp == 2 && opened.editing.holder?.isStale == false && !opened.model.hasChanges)
    }

    @Test func rule4ASaveWithoutAnswerStaysUnsavedAndTheResendGetsThe409() async {
        let opened = await open()
        opened.service.state.withLock { $0.losesSaves = 1 }
        opened.model.change(opened.model.holds[1].id) { $0.color = "red" }
        await opened.model.save()
        #expect(opened.model.hasChanges && opened.editing.holder?.stamp == 1 && opened.editing.holder?.isStale == false)

        await opened.model.save()
        #expect(opened.sent.map(\.stamp) == [1, 1] && opened.editing.holder?.isStale == true)
    }

    @Test func rule4AnAddedHoldWhoseSaveLandedIsThereOnceAfterTheNewestAreLoaded() async throws {
        let opened = await open()
        opened.service.state.withLock { $0.losesSaves = 1 }
        opened.model.add(x: 0.5, y: 0.8)
        let id = try #require(opened.model.selectedId)
        await opened.model.save()
        #expect(opened.model.hasChanges && opened.editing.holder?.isStale == false)

        await opened.model.save()
        #expect(opened.editing.holder?.isStale == true && opened.model.failure == TrainingText.savedMeanwhile)

        await opened.editing.loadNewest()
        #expect(opened.model.holds.filter { $0.id == id }.count == 1 && opened.model.holds.count == 4 && !opened.model.hasChanges)
    }

    @Test func rule4DiscardingAfterSuchASaveReadsTheNewestLabels() async {
        let opened = await open()
        let id = opened.model.holds[1].id
        opened.service.state.withLock { $0.losesSaves = 1 }
        opened.model.change(id) { $0.color = "red" }
        await opened.model.save()
        opened.model.discard()
        opened.service.state.withLock { $0.failsDrafts = true }
        await opened.editing.readAfterDiscard()
        #expect(opened.model.needsReading && opened.model.failure == HoldEditorText.mayHaveArrived)

        opened.service.state.withLock { $0.failsDrafts = false }
        await opened.editing.readAfterDiscard()
        #expect(opened.editing.holder?.stamp == 2 && !opened.model.needsReading)
        #expect(opened.model.holds.first { $0.id == id }?.color == "red")
    }

    @Test func rule4AnEditBegunMeanwhileKeepsItsOwnStamp() async {
        let opened = await open()
        opened.service.state.withLock { $0.losesSaves = 1 }
        opened.model.change(opened.model.holds[1].id) { $0.color = "red" }
        await opened.model.save()
        opened.model.discard()
        opened.model.change(opened.model.holds[0].id) { $0.color = "blue" }
        let reads = opened.reads
        #expect(await opened.editing.readAfterDiscard())
        #expect(opened.editing.holder?.stamp == 1 && opened.model.hasChanges && opened.reads == reads)
    }

    @Test func rule4TheReadAfterADiscardStopsAtARefusal() async {
        let opened = await open()
        opened.service.state.withLock { $0.losesSaves = 1 }
        opened.model.change(opened.model.holds[1].id) { $0.color = "red" }
        await opened.model.save()
        opened.model.discard()
        opened.service.state.withLock { $0.draftRefusal = .rateLimited(retryAfter: nil) }
        #expect(await opened.editing.readAfterDiscard())
        opened.service.state.withLock { $0.draftRefusal = .status(404) }
        #expect(await opened.editing.readAfterDiscard() == false)
        #expect(opened.model.failure == TrainingText.message(for: APIError.status(404)))
    }

    @Test func rule5AnUpdateKeepsWhatItLeavesOut() async throws {
        let opened = await open()
        let before = opened.stored.holds[0]
        opened.model.change(before.id) { $0.color = "red" }
        await opened.model.save()
        var expected = before
        expected.color = "red"
        #expect(opened.sent.first?.updated == [expected])

        opened.model.change(before.id) { $0.outline = .circle }
        await opened.model.save()
        let circle = try #require(opened.sent.last?.updated.first)
        #expect(circle.shape == nil && circle.name == "Jug" && circle.detected && circle.volumeHint)
    }

    @Test func rule6OneTapIsOnePutAlsoForANamedKickboardSmoothHold() async throws {
        let opened = await open()
        opened.model.add(x: 0.5, y: 0.8)
        let id = try #require(opened.model.selectedId)
        let smooth = HoldShape(through: [
            DocumentPoint(dx: -0.03, dy: -0.03), DocumentPoint(dx: 0.03, dy: -0.03), DocumentPoint(dx: 0, dy: 0.04),
        ])
        opened.model.change(id) {
            ($0.name, $0.isOnKickboard, $0.outline) = ("Foot chip", true, smooth)
        }
        await opened.model.save()

        #expect(opened.sent.count == 1 && !opened.model.hasChanges && opened.model.holds.first { $0.id == id }?.outline == smooth)
        #expect(opened.sent.first?.added.first?.shape == smooth.points)
    }

    @Test func oneSaveHasTheAddedTheChangedAndTheDeletedHolds() async throws {
        let opened = await open()
        let holds = opened.stored.holds
        opened.model.change(holds[1].id) { $0.color = "blue" }
        opened.model.delete(holds[2].id)
        opened.model.add(x: 0.9, y: 0.9)
        let added = try #require(opened.model.selectedId)
        await opened.model.save()

        var changed = holds[1]
        changed.color = "blue"
        let new = TrainingLabelHold(
            id: added, x: 0.9, y: 0.9, radius: 0.02, shape: nil, color: nil, category: "Hand", material: "PU", handType: nil,
            onKickboard: false, name: nil)
        #expect(opened.sent == [TrainingDraftSave(stamp: 1, added: [new], updated: [changed], deleted: [holds[2].id])])
    }

    @Test func undoAndRedoWorkOnLabels() async {
        let opened = await open()
        let id = opened.model.holds[1].id
        opened.model.change(id) { $0.color = "blue" }
        opened.model.undo()
        #expect(!opened.model.hasChanges)
        opened.model.redo()
        #expect(opened.model.holds.first { $0.id == id }?.color == "blue" && opened.model.hasChanges)
    }
}

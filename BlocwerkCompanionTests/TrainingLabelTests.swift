import Foundation
import Testing
@testable import Blocwerk

/// Labelling a training photo: the edit, its save against the stamp, the areas, "Next not checked" and Confirm.
@MainActor
struct TrainingLabelTests {
    private func setUp(_ labels: FakeLabels = .detected(3)) async -> (FakeWallTrainingService, TrainingLabelModel) {
        let service = FakeWallTrainingService()
        let id = UUID()
        service.state.withLock {
            $0.projects = [FakeWallTrainingService.project(id)]
            $0.labels[id] = labels
        }
        let model = TrainingLabelModel(projectId: id, service: service)
        await model.load()
        return (service, model)
    }

    @Test func anEditIsSavedAsAddedChangedAndDeletedHolds() async throws {
        let (service, model) = await setUp()
        let (first, second) = (model.holds[0].id, model.holds[1].id)
        model.change(first) { $0.color = "red" }
        model.delete(second)
        model.isAdding = true
        model.add(x: 0.9, y: 0.9)
        let added = try #require(model.selectedId)

        let save = model.changes
        #expect(save.added.map(\.id) == [added] && save.updated.map(\.id) == [first] && save.deleted == [second])
        #expect(save.stamp == 1 && !model.isAdding)

        await model.save()
        #expect(model.stamp == 2 && !model.hasChanges && model.notice == "3 changes saved.")
        let stored = try #require(service.state.withLock { $0.labels[model.projectId] })
        #expect(stored.holds.map(\.id) == [first, model.holds[1].id, added] && stored.holds[0].color == "red")
    }

    @Test func aSaveOnLabelsSavedMeanwhileStopsUntilTheNewestAreRead() async {
        let (service, model) = await setUp()
        service.state.withLock { $0.labels[model.projectId]?.stamp = 7 }
        model.change(model.holds[0].id) { $0.x = 0.2 }

        await model.save()
        #expect(model.isStale && !model.editable && model.failure == FakeWallTrainingService.stale)

        await model.load()
        #expect(!model.isStale && model.editable && model.stamp == 7 && !model.hasChanges)
    }

    @Test func nextNotCheckedWalksTheUncheckedHoldsInTurn() async {
        let (_, model) = await setUp()
        let ids = model.holds.map(\.id)
        model.step(1)
        #expect(model.selectedId == ids[0])
        model.step(1)
        model.step(1)
        model.step(1)
        #expect(model.selectedId == ids[0])
        model.step(-1)
        #expect(model.selectedId == ids[2])
    }

    @Test func areasAreDrawnSavedAndWaitForHoldChanges() async {
        let (service, model) = await setUp()
        model.drawKind = .ignore
        model.drawReason = .mat
        model.addArea(from: .init(x: 0.1, y: 0.1), to: .init(x: 0.3, y: 0.2))
        model.addArea(from: .init(x: 0.5, y: 0.5), to: .init(x: 0.501, y: 0.6))
        model.setWholeImageChecked(true)
        #expect(model.areas.count == 1 && model.areas[0].title == "Ignore: a mat" && model.confirmBlocked == "Save or remove the drawn areas first.")

        model.change(model.holds[0].id) { $0.radius = 0.03 }
        await model.saveAreas()
        #expect(model.failure == "Save or undo the hold changes first.")

        model.discard()
        await model.saveAreas()
        #expect(model.notice == "Areas saved." && model.confirmBlocked == nil && model.stamp == 2)
        #expect(service.state.withLock { $0.labels[model.projectId]?.wholeImageChecked } == true)
    }

    @Test func whileDetectingNothingIsEditableAndAFailureOffersDetectAgain() async {
        var detecting = FakeLabels.detected(0)
        detecting.detection = "Running"
        let (_, waiting) = await setUp(detecting)
        #expect(waiting.draft?.isDetecting == true && !waiting.editable)

        var failed = FakeLabels.detected(0)
        failed.detection = "Failed"
        let (_, model) = await setUp(failed)
        #expect(model.draft?.canRetry == true && model.editable)
        await model.detectAgain()
        #expect(model.draft?.isDetecting == true)
    }

    @Test func confirmIsCheckedFirstAndAnswersTheVersion() async {
        let (service, labels) = await setUp()
        service.state.withLock { $0.checkBlocks = ["Say where the photo comes from."] }
        let confirm = TrainingConfirmModel(projectId: labels.projectId, service: service)
        await confirm.runCheck()
        #expect(confirm.check?.canConfirm == false && confirm.check?.summary == "3 holds, 3 checked, 0 detections deleted.")
        #expect(await confirm.confirm(stamp: labels.stamp) == nil && confirm.message == "Say where the photo comes from.")

        service.state.withLock { $0.checkBlocks = [] }
        #expect(await confirm.confirm(stamp: labels.stamp) == 1 && confirm.message == "Version 1 confirmed.")
    }
}

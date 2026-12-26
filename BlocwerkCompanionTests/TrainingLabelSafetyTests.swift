import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// What the label editor must never lose or send twice, and what it shows where it cannot edit.
@MainActor
struct TrainingLabelSafetyTests {
    private func setUp(gate: AsyncGate? = nil) async -> (FakeWallTrainingService, TrainingLabelModel) {
        let service = FakeWallTrainingService(gate: gate)
        let id = UUID()
        service.state.withLock {
            $0.projects = [FakeWallTrainingService.project(id)]
            $0.labels[id] = .detected(2)
        }
        let model = TrainingLabelModel(projectId: id, service: service)
        await model.load()
        return (service, model)
    }

    @Test func anAreaEditWhileASaveIsUnderWayIsNotTaken() async {
        let gate = AsyncGate()
        let (service, model) = await setUp(gate: gate)
        model.addArea(from: .init(x: 0.1, y: 0.1), to: .init(x: 0.4, y: 0.3))
        let saving = Task { await model.saveAreas() }
        await gate.requested()

        #expect(model.isSaving && !model.mayEdit)
        model.addArea(from: .init(x: 0.5, y: 0.5), to: .init(x: 0.8, y: 0.8))
        model.removeArea(model.areas[0].id)
        #expect(model.areas.count == 1)

        gate.release()
        await saving.value
        #expect(model.areas.count == 1 && !model.areasChanged && service.state.withLock { $0.saves } == 1)
    }

    @Test func aSecondTapOnSaveAreasSendsNothing() async {
        let gate = AsyncGate()
        let (service, model) = await setUp(gate: gate)
        model.setWholeImageChecked(true)
        let first = Task { await model.saveAreas() }
        await gate.requested()

        await model.saveAreas()
        gate.release()
        await first.value

        #expect(service.state.withLock { $0.saves } == 1 && !model.isStale && model.notice == "Areas saved.")
    }

    @Test func anOlderInstanceOrDetectingShowsThePhotoAndTheWebInstead() async {
        let refused = TrainingLabelModel(projectId: UUID(), service: RefusingTrainingService())
        await refused.load()
        #expect(refused.showsFallback && refused.draft == nil)
        #expect(refused.failure == "Wall Training is not available from the app on this instance, or the project is gone.")

        let service = FakeWallTrainingService()
        let id = UUID()
        var detecting = FakeLabels.detected(0)
        detecting.detection = "Running"
        service.state.withLock { $0.labels[id] = detecting }
        let waiting = TrainingLabelModel(projectId: id, service: service)
        await waiting.load()
        #expect(waiting.showsFallback)

        let (_, ready) = await setUp()
        #expect(!ready.showsFallback && !ready.hasUnsaved)
        ready.setWholeImageChecked(true)
        #expect(ready.hasUnsaved)
    }

    @Test func aRefusedConfirmDropsTheCheckAndAMovedStampToo() async {
        let (service, labels) = await setUp()
        let confirm = TrainingConfirmModel(projectId: labels.projectId, service: service)
        await confirm.runCheck()
        #expect(confirm.check?.canConfirm == true)
        #expect(await confirm.confirm(stamp: 99) == nil && confirm.check == nil && confirm.message == FakeWallTrainingService.stale)

        await confirm.runCheck()
        confirm.reset()
        #expect(confirm.check == nil)
    }

    @Test func spotsOnThePhotoAreFractionsAndBack() {
        let size = CGSize(width: 400, height: 300)
        let spot = TrainingLabelCanvas.fraction(CGPoint(x: 100, y: 225), in: size)
        #expect(spot == TrainingAreaPoint(x: 0.25, y: 0.75))
        #expect(TrainingLabelCanvas.point(spot, in: size) == CGPoint(x: 100, y: 225))
        #expect(TrainingLabelCanvas.fraction(.zero, in: .zero) == TrainingAreaPoint(x: 0, y: 0))
    }

    @Test func confirmsAnswerIsShownByTheLabelsAfterThePageIsReadAgain() async {
        let (_, model) = await setUp()
        await model.load()
        model.showConfirmAnswer("Only a draft can be confirmed.", taken: false)
        #expect(model.failure == "Only a draft can be confirmed.")
        model.showConfirmAnswer("Version 1 confirmed.", taken: true)
        #expect(model.notice == "Version 1 confirmed." && model.failure == nil)
        model.showConfirmAnswer(nil, taken: false)
        #expect(model.notice == "Version 1 confirmed.")
    }
}

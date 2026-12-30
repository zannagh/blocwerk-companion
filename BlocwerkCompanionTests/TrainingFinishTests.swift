import Foundation
import Testing
@testable import Blocwerk

/// "Finish": the three questions, and what sending does.
@MainActor
struct TrainingFinishTests {
    private let service = FakeWallTrainingService()
    private let id = UUID()

    private func open(_ fake: FakeLabels = .detected(3)) async throws -> (TrainingFinishModel, TrainingLabelModel) {
        service.state.withLock { state in
            state.projects = [FakeWallTrainingService.project(id)]
            state.labels[id] = fake
        }
        let labels = TrainingLabelModel(projectId: id, service: service)
        await labels.load()
        let model = TrainingFinishModel(project: try await service.project(id), labels: labels)
        await model.open()
        return (model, labels)
    }

    @Test func theQuestionsAreAskedInTurn() async throws {
        let (model, _) = try await open()
        #expect(model.missing == "Say whether every hold has an outline.")
        model.everyHold = false
        #expect(model.missing?.hasPrefix("Check at least one hold first") == true)
        model.everyHold = true
        #expect(model.missing == "Say whether a person is in the photo.")
        model.person = true
        #expect(model.missing == "Mark every person first.")
        model.person = false
        #expect(model.missing == "Say who took the photo.")
        model.ownPhoto = false
        #expect(model.missing == "Say where the photo comes from.")
        model.rights.source = .permission
        #expect(model.missing == "Say who gave you permission.")
        model.rights.detail = "The owner of the wall."
        #expect(model.missing == nil)
    }

    @Test func sendingSavesTheSourceAndTheAnswerThenConfirms() async throws {
        let (model, _) = try await open()
        (model.everyHold, model.person, model.ownPhoto) = (true, false, true)
        #expect(await model.send() == "Version 1 confirmed.")
        let stored = service.state.withLock { ($0.labels[id], $0.projects.first) }
        #expect(stored.0?.wholeImageChecked == true && stored.1?.state == "Confirmed")
        #expect(stored.1?.rights.source == .ownPhoto && stored.1?.rights.accepted == true)
    }

    @Test func aSendThatStoppedHalfwayIsSentAgain() async throws {
        let (model, _) = try await open()
        (model.everyHold, model.person, model.ownPhoto) = (true, false, true)
        service.state.withLock { $0.checkBlocks = ["Not yet."] }
        #expect(await model.send() == nil && model.failure == "Not yet." && !model.isStale)
        service.state.withLock { $0.checkBlocks = [] }
        #expect(await model.send() == "Version 1 confirmed.")
    }

    @Test func labelsSavedElsewhereAreNotSent() async throws {
        let (model, _) = try await open()
        (model.everyHold, model.person, model.ownPhoto) = (true, false, true)
        service.state.withLock { $0.labels[id]?.stamp = 9 }
        #expect(await model.send() == nil && model.isStale && model.failure == TrainingText.savedMeanwhile)
    }

    @Test func theStatementsVersionGoesBackWithTheAnswer() throws {
        let rights = TrainingRights(
            source: .ownPhoto, detail: nil, licenceName: nil, licenceText: nil, authorCredit: nil, accepted: true,
            statementVersion: 2)
        let sent = try JSONSerialization.jsonObject(with: JSONEncoder().encode(rights)) as? [String: Any]
        #expect(sent?["statementVersion"] as? Int == 2)
    }
}

import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct ActivityTrainingDeleteTests {
    private let now = Date(timeIntervalSince1970: 1_795_000_000)
    private let row = UUID()

    @Test func deletesTheRowByItsKindAndReadsTheActivityAgain() async {
        let service = TrainingDeleteStub(now: now)
        let id = ActivityFixtures.activities(now: now)[0].id
        let model = ActivityDetailViewModel()
        await model.load(id, from: service)
        await model.deleteTraining(.hangboard, id: row, of: id, from: service)
        await model.deleteTraining(.pullups, id: row, of: id, from: service)
        #expect(service.deleted == ["hangboard \(row)", "pullups \(row)"])
        #expect(service.readCount == 3)
        #expect(model.trainingError == nil)
    }

    @Test func aFailedDeleteSaysSoAndKeepsThePage() async {
        let service = TrainingDeleteStub(now: now, failure: .status(500))
        let id = ActivityFixtures.activities(now: now)[0].id
        let model = ActivityDetailViewModel()
        await model.load(id, from: service)
        await model.deleteTraining(.hangboard, id: row, of: id, from: service)
        #expect(model.trainingError != nil)
        #expect(service.readCount == 1)
    }
}

import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct ActivityDeleteTests {
    private let now = Date(timeIntervalSince1970: 1_795_000_000)

    private func model(_ service: TrainingDeleteStub) async -> (ActivityViewModel, UUID) {
        let model = ActivityViewModel(service: service, today: CalendarDay.today(now: now))
        await model.load()
        return (model, ActivityFixtures.activities(now: now)[0].id)
    }

    @Test func aDeleteCallsTheRouteAndTheListLosesTheActivity() async {
        let service = TrainingDeleteStub(now: now)
        let (model, id) = await model(service)
        await model.deleteActivity(id)
        #expect(service.deleted == ["activity \(id)"])
        #expect(model.content?.activities.contains { $0.id == id } == false)
        #expect(model.canDeleteActivities)
        #expect(model.notice == nil)
    }

    @Test func anOlderInstanceAnswering405StopsOfferingIt() async {
        let service = TrainingDeleteStub(now: now, failure: .status(405))
        let (model, id) = await model(service)
        await model.deleteActivity(id)
        #expect(!model.canDeleteActivities)
        #expect(model.activityDelete == nil)
        #expect(model.notice != nil)
    }

    @Test func a404ForAnActivityStillThereIsAnOlderInstanceToo() async {
        let service = TrainingDeleteStub(now: now, failure: .status(404), keepsDeleted: true)
        let (model, id) = await model(service)
        await model.deleteActivity(id)
        #expect(!model.canDeleteActivities)
    }

    @Test func a404ForAnActivityAlreadyGoneJustReloads() async {
        let service = TrainingDeleteStub(now: now, failure: .status(404))
        let (model, id) = await model(service)
        await model.deleteActivity(id)
        #expect(model.canDeleteActivities)
        #expect(model.content?.activities.contains { $0.id == id } == false)
    }

    @Test func otherFailuresSaySoAndKeepTheDelete() async {
        let service = TrainingDeleteStub(now: now, failure: .status(500))
        let (model, id) = await model(service)
        await model.deleteActivity(id)
        #expect(model.canDeleteActivities)
        #expect(model.notice != nil)
    }

    @Test func theRouteIsTheDeviceOne() {
        let id = UUID(uuidString: "6E1B0D52-4C0B-4F7B-9B8E-1F2A3B4C5D6E")!
        #expect(ActivityPaths.deleteActivity(id).hasPrefix("/api/v1/activities/"))
        #expect(ActivityPaths.deleteActivity(id).lowercased().hasSuffix(id.uuidString.lowercased()))
    }
}

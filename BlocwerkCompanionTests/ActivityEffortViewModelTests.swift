import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct ActivityEffortViewModelTests {
    private let now = Date(timeIntervalSince1970: 1_795_000_000)

    private func loaded(_ service: EffortStubService) async throws -> (ActivityDetailViewModel, UUID) {
        let id = ActivityFixtures.activities(now: now)[0].id
        let model = ActivityDetailViewModel()
        await model.load(id, from: service)
        _ = try #require(detail(model))
        return (model, id)
    }

    private func detail(_ model: ActivityDetailViewModel) -> ActivityDetail? {
        if case .loaded(let detail) = model.state {
            return detail
        }
        return nil
    }

    @Test func savesAndClearsTheRating() async throws {
        let service = EffortStubService(now: now)
        let (model, id) = try await loaded(service)
        await model.saveEffort(id, rating: 4, to: service)
        #expect(detail(model)?.effort == .rated(4))
        await model.saveEffort(id, rating: nil, to: service)
        #expect(detail(model)?.effort == .unrated)
        #expect(service.saved == [4, nil])
        #expect(model.effortError == nil)
        #expect(!model.isSavingEffort)
    }

    @Test func aFailedSaveKeepsTheRatingAndSaysWhy() async throws {
        let service = EffortStubService(now: now, failure: .status(500))
        let (model, id) = try await loaded(service)
        await model.saveEffort(id, rating: 2, to: service)
        #expect(detail(model)?.effort == .rated(7))
        #expect(model.effortError == "Could not save the effort. Check your connection and try again.")
    }

    @Test func notFoundOnAnActivityThatStillExistsHidesTheControl() async throws {
        let service = EffortStubService(now: now, failure: .status(404))
        let (model, id) = try await loaded(service)
        await model.saveEffort(id, rating: 2, to: service)
        #expect(detail(model)?.effort == .unsupported)
        #expect(model.effortError == "This instance cannot save effort ratings yet.")
    }

    @Test func notFoundOnAGoneActivitySaysItIsGone() async throws {
        let service = EffortStubService(now: now, failure: .status(404), isGone: true)
        let (model, id) = try await loaded(service)
        await model.saveEffort(id, rating: 2, to: service)
        guard case .loaded(nil) = model.state else {
            Issue.record("still shown")
            return
        }
    }

    @Test func savingTheLengthKeepsTheRating() async throws {
        let service = FixtureActivityService(now: now)
        let id = ActivityFixtures.activities(now: now)[0].id
        let model = ActivityDetailViewModel()
        await model.load(id, from: service)
        await model.saveDuration(id, minutes: 50, to: service)
        #expect(detail(model)?.effort == .rated(7))
    }
}

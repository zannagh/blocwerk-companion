import Foundation
import os
import Testing
@testable import Blocwerk

/// The session rating on an activity's page.
@MainActor
struct ActivitySessionRatingViewModelTests {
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

    @Test func showsTheRatingGivenAtTheEnd() async throws {
        let (model, _) = try await loaded(EffortStubService(now: now, sessionRating: .rated(4)))
        #expect(detail(model)?.sessionRating == .rated(4))
        #expect(detail(model)?.sessionRating.rating == 4)
    }

    @Test func changesAndClearsTheRating() async throws {
        let service = EffortStubService(now: now, sessionRating: .rated(4))
        let (model, id) = try await loaded(service)
        await model.saveRating(id, rating: 2, to: service)
        #expect(detail(model)?.sessionRating == .rated(2))
        await model.saveRating(id, rating: nil, to: service)
        #expect(detail(model)?.sessionRating == .unrated)
        #expect(service.savedRatings == [2, nil])
        #expect(service.saved.isEmpty)
        #expect(model.ratingError == nil)
        #expect(!model.isSavingRating)
    }

    @Test func aSavedRating_tellsTheOtherViews() async throws {
        let service = EffortStubService(now: now, sessionRating: .rated(4))
        let (model, id) = try await loaded(service)
        let heard = OSAllocatedUnfairLock(initialState: 0)
        let observer = NotificationCenter.default.addObserver(forName: .activityEdited, object: nil, queue: nil) { _ in
            heard.withLock { $0 += 1 }
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        await model.saveRating(id, rating: 2, to: service)
        #expect(heard.withLock { $0 } > 0)
    }

    @Test func ratesAnUnratedSession_andKeepsTheEffort() async throws {
        let service = EffortStubService(now: now, sessionRating: .unrated)
        let (model, id) = try await loaded(service)
        let effort = detail(model)?.effort
        await model.saveRating(id, rating: 5, to: service)
        #expect(detail(model)?.sessionRating == .rated(5))
        #expect(detail(model)?.effort == effort)
    }

    @Test func aFailedSaveKeepsTheRatingAndSaysWhy() async throws {
        let service = EffortStubService(now: now, failure: .status(500), sessionRating: .rated(3))
        let (model, id) = try await loaded(service)
        await model.saveRating(id, rating: 1, to: service)
        #expect(detail(model)?.sessionRating == .rated(3))
        #expect(model.ratingError == "Could not save the rating. Check your connection and try again.")
        #expect(model.effortError == nil)
    }

    @Test func notFoundOnAnActivityThatStillExistsHidesTheStars() async throws {
        let service = EffortStubService(now: now, failure: .status(404), sessionRating: .rated(3))
        let (model, id) = try await loaded(service)
        await model.saveRating(id, rating: 2, to: service)
        #expect(detail(model)?.sessionRating == .unsupported)
        #expect(model.ratingError == "This instance cannot save session ratings yet.")
    }

    @Test func notFoundOnAGoneActivitySaysItIsGone() async throws {
        let service = EffortStubService(now: now, failure: .status(404), isGone: true, sessionRating: .rated(3))
        let (model, id) = try await loaded(service)
        await model.saveRating(id, rating: 2, to: service)
        guard case .loaded(nil) = model.state else {
            Issue.record("still shown")
            return
        }
    }

    @Test func withoutAServiceNothingIsSaved() async throws {
        let service = EffortStubService(now: now, sessionRating: .rated(3))
        let (model, id) = try await loaded(service)
        await model.saveRating(id, rating: 2, to: nil)
        #expect(detail(model)?.sessionRating == .rated(3))
        #expect(service.savedRatings.isEmpty)
    }
}

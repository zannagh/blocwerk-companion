import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct SessionEndModelTests {
    private func model() -> SessionEndModel {
        SessionEndModel(activity: ActivityDetail(
            id: UUID(), startedAt: .now, durationMinutes: 40, durationIsManual: false, boulders: [], hangboard: [],
            pullups: [], wallName: nil, effort: .unrated, sessionRating: .unrated))
    }

    @Test func savesBothApart() async {
        let model = model()
        let service = SessionStubService()
        await model.save(rating: 4, to: service)
        await model.save(effort: 7, to: service)
        #expect(service.calls == ["rating 4", "effort 7"])
        #expect(model.rating == .rated(4))
        #expect(model.effort == .rated(7))
    }

    @Test func aFailedSaveKeepsTheOldValueAndSaysSo() async {
        let model = model()
        await model.save(rating: 4, to: SessionStubService(isOffline: true))
        #expect(model.rating == .unrated)
        #expect(model.ratingError != nil)
        #expect(!model.isRated)
    }
}

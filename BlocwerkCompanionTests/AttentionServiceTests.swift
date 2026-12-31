import Foundation
import Testing
@testable import Blocwerk

/// The routes of "Needs your attention": an older server, the count and the answers.
@MainActor
struct AttentionServiceTests {
    private let gym = UUID()

    private func stub(_ answers: @escaping @Sendable (URLRequest) -> (Int, Data)) -> (HTTPAttentionService, URL) {
        let (session, base) = StubURLProtocol.session(answers)
        return (HTTPAttentionService(client: APIClient(baseURL: base, session: session)), base)
    }

    private nonisolated static func votes(set: String, leading: String, disputed: Bool) -> Data {
        Data(#"""
        {"laps":[{"lap":1,"setGrade":"\#(set)","disputed":\#(disputed),"votes":[],"canVote":false,"canDecide":true,
        "leading":{"grade":"\#(leading)","label":"\#(leading)"}}]}
        """#.utf8)
    }

    private func dispute() -> AttentionEntry {
        AttentionEntry(
            kind: "DisputedGrade", group: "WallsAndBoulders", entryId: UUID(), title: "t", time: .now, path: "/",
            wallId: UUID(), gymId: gym, grade: AttentionGrade(lap: 1, setGrade: "6A", moveTo: "6A+"), seen: [])
    }

    @Test func anOlderServerShowsNothing() async throws {
        let (service, _) = stub { _ in (404, Data()) }
        #expect(try await service.list() == nil)
        #expect(try await service.count() == nil)
        let badge = AttentionBadge()
        await badge.refresh(service, owner: "a")
        #expect(badge.count == nil)
        let model = AttentionModel(service: service)
        await model.load()
        #expect(model.state == .unavailable)
    }

    @Test func theCountIsReadOncePerTwoMinutesAndForgottenWithThePerson() async {
        let (service, base) = stub { _ in (200, Data(#"{"count":3}"#.utf8)) }
        let badge = AttentionBadge()
        let start = Date.now
        await badge.refresh(service, owner: "a", now: start)
        await badge.refresh(service, owner: "a", now: start.addingTimeInterval(60))
        #expect(badge.count == 3 && StubURLProtocol.recorded(for: base).count == 1)
        await badge.refresh(service, owner: nil, now: start.addingTimeInterval(61))
        #expect(badge.count == nil)
    }

    @Test func movingTheGradeReadsTheVotesAndThenDecides() async throws {
        let (service, base) = stub { _ in (200, Self.votes(set: "6A", leading: "6A+", disputed: true)) }
        let entry = dispute()
        try await service.answer(entry, .moveGrade)
        let boulder = "/api/v1/gyms/\(WallPaths.id(gym))/boulders/\(WallPaths.id(entry.entryId))"
        let sent = StubURLProtocol.recorded(for: base).map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" }
        #expect(sent == ["GET \(boulder)/grade-vote", "POST \(boulder)/grade-vote/decide"])
    }

    @Test(arguments: [("6A", "6B", true, HTTPAttentionService.changed), ("6A", "6A+", false, HTTPAttentionService.decided)])
    func aQuestionThatHasChangedIsNotAnswered(set: String, leading: String, disputed: Bool, sentence: String) async {
        let (service, base) = stub { _ in (200, Self.votes(set: set, leading: leading, disputed: disputed)) }
        let model = AttentionModel(service: service)
        await model.answer(dispute(), .keepGrade)
        #expect(model.message == sentence)
        #expect(!StubURLProtocol.recorded(for: base).contains { $0.httpMethod == "POST" })
    }
}

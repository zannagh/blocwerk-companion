import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// What an answer sends, when it is refused, which entries have one, and whose count is shown.
@MainActor
struct AttentionAnswerTests {
    private nonisolated static func votes(count: Int) -> Data {
        Data(#"""
        {"laps":[{"lap":1,"setGrade":"6A","disputed":true,"canVote":false,"canDecide":true,
        "votes":[{"grade":"6A+","label":"6A+","count":\#(count)}],"leading":{"grade":"6A+","label":"6A+"}}]}
        """#.utf8)
    }

    private func stub(_ answers: @escaping @Sendable (URLRequest) -> (Int, Data)) -> (HTTPAttentionService, URL) {
        let (session, base) = StubURLProtocol.session(answers)
        return (HTTPAttentionService(client: APIClient(baseURL: base, session: session)), base)
    }

    private func entry(_ kind: String, grade: AttentionGrade? = nil, wallId: UUID? = UUID()) -> AttentionEntry {
        AttentionEntry(
            kind: kind, group: "PeopleAsking", entryId: UUID(), title: "t", time: .now, path: "/", wallId: wallId,
            grade: grade, seen: [GradeVoteCount(grade: "6A+", label: "6A+", count: 2)])
    }

    private func sent(_ base: URL) throws -> [String: Any] {
        let body = try #require(StubURLProtocol.recorded(for: base).last { $0.httpMethod == "POST" }?.httpBody)
        return try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
    }

    @Test(arguments: [(AttentionAnswer.keepGrade, "keep", String?.none), (.moveGrade, "move", "6A+")])
    func aGradeAnswerSaysWhichAndWhatWasSeen(answer: AttentionAnswer, action: String, grade: String?) async throws {
        let (service, base) = stub { _ in (200, Self.votes(count: 2)) }
        try await service.answer(
            entry("DisputedGrade", grade: AttentionGrade(lap: 1, setGrade: "6A", moveTo: "6A+")), answer)
        let body = try sent(base)
        #expect(body["action"] as? String == action && body["grade"] as? String == grade)
        #expect(body["setGradeSeen"] as? String == "6A" && body["lap"] as? Int == 1)
        #expect((body["votesSeen"] as? [[String: Any]])?.first?["count"] as? Int == 2)
    }

    @Test(arguments: [(AttentionAnswer.approve, "approve"), (.decline, "decline")])
    func aJoinDecisionSaysWhich(answer: AttentionAnswer, action: String) async throws {
        let (service, base) = stub { _ in (200, Data("{}".utf8)) }
        let request = entry("AccessRequest")
        try await service.answer(request, answer)
        #expect(try sent(base)["action"] as? String == action)
        #expect(StubURLProtocol.recorded(for: base).last?.url?.path().contains(WallPaths.id(request.entryId)) == true)
    }

    @Test func votesThatChangedUnderTheSameLeadingGradeAreNotDecided() async {
        let (service, base) = stub { _ in (200, Self.votes(count: 3)) }
        let model = AttentionModel(service: service)
        let dispute = entry("DisputedGrade", grade: AttentionGrade(lap: 1, setGrade: "6A", moveTo: "6A+"))
        await model.answer(dispute, .moveGrade)
        #expect(model.message == HTTPAttentionService.changed && model.failedEntry == dispute.id)
        #expect(!StubURLProtocol.recorded(for: base).contains { $0.httpMethod == "POST" })
    }

    @Test func theListKeepsTheVotesItWasReadWith() async throws {
        let (service, _) = stub { request in
            if request.url?.path().hasSuffix("grade-vote") == true {
                return (200, Self.votes(count: 2))
            }
            return (200, Data(#"""
            {"count":1,"moreReports":0,"entries":[{"kind":"DisputedGrade","group":"WallsAndBoulders",
            "id":"\#(UUID())","title":"t","time":"2026-12-30T10:00:00Z","wallId":"\#(UUID())",
            "grade":{"lap":1,"setGrade":"6A","moveTo":"6A+"}}]}
            """#.utf8))
        }
        let list = try #require(try await service.list())
        #expect(list.entries.first?.seen?.first?.count == 2)
        // No path and no answers: the entry stays, and so does the list.
        #expect(list.entries.first?.path == nil && list.entries.first?.answers == nil)
        #expect(list.entries.first.flatMap(AttentionDestination.of) != nil)
        #expect(AttentionDestination.of(entry("GymClaim").without(path: true)) == nil)
    }

    @Test func onlyWhatHasWhatItNeedsIsAnsweredInTheApp() async throws {
        let bare = entry("DisputedGrade")
        #expect(bare.disputedQuestion == nil && bare.joinWallId == nil)
        #expect(entry("AccessRequest", wallId: nil).joinWallId == nil)
        let (service, base) = stub { _ in (200, Data("{}".utf8)) }
        try await service.answer(bare, .approve)
        #expect(StubURLProtocol.recorded(for: base).isEmpty, "no join decision for a boulder's id")
    }

    @Test func anotherPersonsCountGoesAtOnceAndALateOneStaysOut() async {
        let (service, _) = stub { _ in (200, Data(#"{"count":3}"#.utf8)) }
        let badge = AttentionBadge()
        await badge.refresh(service, owner: "a")
        badge.follow("b")
        #expect(badge.count == nil)
        badge.take(5, owner: "a")
        #expect(badge.count == nil)
        badge.follow(nil)
        badge.take(5, owner: "b")
        #expect(badge.count == nil)
    }

    @Test func aFailedReadIsRetriedAndARefusalEmptiesTheCount() async {
        let status = Mutex([500, 200, 403])
        let (service, base) = stub { _ in
            let next = status.withLock { $0.count > 1 ? $0.removeFirst() : $0[0] }
            return (next, Data(#"{"count":3}"#.utf8))
        }
        let badge = AttentionBadge()
        let start = Date.now
        await badge.refresh(service, owner: "a", now: start)
        await badge.refresh(service, owner: "a", now: start.addingTimeInterval(1))
        #expect(badge.count == 3 && StubURLProtocol.recorded(for: base).count == 2)
        await badge.refresh(service, owner: "a", now: start.addingTimeInterval(200))
        #expect(badge.count == nil)
    }
}

private extension AttentionEntry {
    func without(path: Bool) -> AttentionEntry {
        var copy = self
        copy.path = path ? nil : copy.path
        return copy
    }
}

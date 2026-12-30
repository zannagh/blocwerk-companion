import Foundation
import Testing
@testable import Blocwerk

/// The vote card: what the answer decodes to, what its buttons send, and what the page does with a refusal.
@MainActor
struct GradeVoteTests {
    private let wall = UUID()
    private let boulder = UUID()
    private let answer = #"{"laps":[{"lap":1,"setGrade":"6B","setLabel":"6B","disputed":true,"#
        + #""votes":[{"grade":"6C","label":"6C","count":2}],"leading":{"grade":"6C","label":"6C"},"mine":null,"#
        + #""below":{"grade":"6A+","label":"6A+"},"above":{"grade":"6B+","label":"6B+"},"canVote":true,"canDecide":true}]}"#

    private func model(_ handler: @escaping StubURLProtocol.Handler) -> (GradeVotesModel, HTTPGradeVoteService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session)
        return (
            GradeVotesModel(boulder: BoulderPlace.wall(wall).path(of: boulder)), HTTPGradeVoteService(client: client), base)
    }

    /// The body with its keys sorted, to compare as text.
    private func body(_ request: URLRequest) throws -> String {
        let object = try JSONSerialization.jsonObject(with: request.httpBody ?? Data())
        return String(decoding: try JSONSerialization.data(withJSONObject: object, options: .sortedKeys), as: UTF8.self)
    }

    @Test func theButtonsSendWhatWasSeen() async throws {
        let answer = self.answer
        let (votes, service, base) = model { _ in (200, Data(answer.utf8)) }
        await votes.load(service)
        let block = try #require(votes.blocks.first)
        #expect(votes.isShown && !votes.isMissing && block.leading?.grade == "6C" && block.mine == nil)
        await votes.vote(service, on: block, pick: .grade("6C"))
        await votes.vote(service, on: block, pick: nil)
        #expect(await votes.decide(service, on: block, moveTo: "6C"))
        #expect(await votes.decide(service, on: block, moveTo: nil))
        let path = "/api/v1/walls/\(WallPaths.id(wall))/boulders/\(WallPaths.id(boulder))/grade-vote"
        let sent = StubURLProtocol.recorded(for: base)
        #expect(sent.map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" } == [
            "GET \(path)", "PUT \(path)", "DELETE \(path)", "POST \(path)/decide", "POST \(path)/decide",
        ])
        #expect(try body(sent[1]) == #"{"grade":"6C","lap":1,"setGradeSeen":"6B"}"#)
        #expect(sent[2].url?.query() == "lap=1")
        let seen = #""setGradeSeen":"6B","votesSeen":[{"count":2,"grade":"6C"}]}"#
        #expect(try body(sent[3]) == #"{"action":"move","grade":"6C","lap":1,"# + seen)
        #expect(try body(sent[4]) == #"{"action":"keep","lap":1,"# + seen)
    }

    @Test func anInstanceWithoutTheRouteKeepsTheProposalCard() async {
        let (votes, service, _) = model { _ in (404, Data()) }
        await votes.load(service)
        #expect(votes.isMissing && !votes.isShown)
    }

    @Test func aFailedReadKeepsTheProposalCardAway() async {
        let (votes, service, _) = model { _ in (500, Data()) }
        await votes.load(service)
        #expect(!votes.isMissing && !votes.isShown)
    }

    @Test func aChangeMeanwhileIsSaidAndReadAgain() async throws {
        let answer = self.answer
        let changed = "The grade or the votes changed meanwhile. Take another look."
        let (votes, service, base) = model { request in
            request.httpMethod == "PUT"
                ? (409, Data(#"{"message":"\#(changed)"}"#.utf8)) : (200, Data(answer.utf8))
        }
        await votes.load(service)
        await votes.vote(service, on: try #require(votes.blocks.first), pick: .grade("6C"))
        #expect(votes.refusal == changed)
        #expect(StubURLProtocol.recorded(for: base).map(\.httpMethod) == ["GET", "PUT", "GET"])
    }

    @Test func theColumnsCountTheSetGradeAsOneVote() {
        let block = GradeVoteBlock(
            lap: 1, setGrade: "6A", setLabel: "V2",
            votes: [GradeVoteCount(grade: "5+", label: "V2", count: 2), GradeVoteCount(grade: "6B", label: "V4-", count: 1)])
        let columns = GradeVoteColumns.columns(block)
        #expect(columns.map(\.label) == ["V2", "V4-"] && columns.map(\.count) == [3, 1])
        #expect(GradeVoteColumns.inWords(columns) == "V2 3, the setter's grade; V4- 1")
    }

    @Test func theCardSaysWhatTheWebSays() {
        let set = GradeVoteBlock(lap: 2, setGrade: "6A", setLabel: "V2")
        #expect(GradeVoteWords.heading(set) == "Grade votes for 2 laps")
        #expect(GradeVoteWords.move(set, to: GradeLabel(grade: "5+", label: "V2")) == "Move to 5+")
        #expect(GradeVoteWords.keep(set) == "Keep V2")
        #expect(GradeVoteChoices(block: set).said(GradeLabel(grade: "6A", label: "V2")) == "Your vote: V2, felt right (2 laps)")
        #expect(GradeVoteWords.question(set) == "Felt like… (2 laps)")
        let none = GradeVoteBlock(lap: 1)
        #expect(GradeVoteWords.question(none) == "Which grade?" && GradeVoteWords.keep(none) == "Leave it without")
        #expect(GradeVoteWords.move(none, to: GradeLabel(grade: "6C", label: "6C")) == "Make it 6C")
    }

    @Test func theSampleShowsOneDisputedLapOfACircuit() async throws {
        let stub = StubGradeVoteService(sample: "setter")
        let laps = try await stub.votes(BoulderPlace.wall(wall).path(of: UUID(uuidString: "745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e")!)).laps
        #expect(laps.map(\.disputed) == [false, true, false] && laps.map(\.canDecide) == [false, true, false])
    }
}

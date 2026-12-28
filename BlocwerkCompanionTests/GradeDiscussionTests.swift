import Foundation
import Testing
@testable import Blocwerk

/// The grade discussion: what the answer decodes to, which routes the model calls, and what a refusal does.
@MainActor
struct GradeDiscussionTests {
    private let wall = UUID()
    private let boulder = UUID()
    private let message = UUID()
    private var open: String {
        #"{"discussion":{"lap":1,"isOpen":true,"setGrade":"6A+","openedAt":"2026-12-20T10:00:00Z","resolvedAt":null,"#
            + #""resolvedGrade":null,"messageCount":1,"canPost":true,"messages":[{"id":"\#(message.uuidString)","#
            + #""authorId":null,"authorName":"Mo","hasAvatar":false,"isDecider":true,"text":"Hello","#
            + #""createdAt":"2026-12-20T11:00:00Z","canDelete":true}]}}"#
    }

    private func model(_ handler: @escaping StubURLProtocol.Handler) -> (GradeDiscussionModel, HTTPGradeDiscussionService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session)
        return (
            GradeDiscussionModel(boulder: BoulderPlace.wall(wall).path(of: boulder)),
            HTTPGradeDiscussionService(client: client), base)
    }

    @Test func itReadsPostsAndDeletes() async throws {
        let answer = open
        let (discussion, service, base) = model { _ in (200, Data(answer.utf8)) }
        await discussion.load(service, lap: 1)
        let shown = try #require(discussion.discussion)
        #expect(shown.isOpen && shown.canPost && !shown.moved && shown.messages.first?.isDecider == true)
        discussion.draft = "  Because of the heel hook.  "
        await discussion.send(service)
        #expect(discussion.draft.isEmpty)
        await discussion.delete(service, try #require(shown.messages.first))
        let path = "/api/v1/walls/\(WallPaths.id(wall))/boulders/\(WallPaths.id(boulder))/grade-discussion"
        let sent = StubURLProtocol.recorded(for: base)
        #expect(sent.map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" } == [
            "GET \(path)", "POST \(path)", "DELETE \(path)/messages/\(WallPaths.id(message))",
        ])
        #expect(sent[0].url?.query == "lap=1")
        #expect(sent[2].url?.query == "lap=1")
    }

    @Test func aRefusalShowsItsReasonAndKeepsTheDraft() async {
        let answer = open
        let (discussion, service, _) = model { request in
            request.httpMethod == "POST"
                ? (409, Data(#"{"message":"This grade is not disputed any more."}"#.utf8)) : (200, Data(answer.utf8))
        }
        await discussion.load(service, lap: 1)
        discussion.draft = "Too late"
        await discussion.send(service)
        #expect(discussion.refusal == "This grade is not disputed any more." && discussion.draft == "Too late")
    }

    @Test func aMissingRouteHidesTheCardAndAClosedRoundSaysHowItEnded() async throws {
        let (none, service, _) = model { _ in (404, Data()) }
        await none.load(service, lap: nil)
        #expect(!none.isShown)
        let closed = #"{"discussion":{"lap":1,"isOpen":false,"setGrade":"6A+","openedAt":null,"resolvedAt":null,"#
            + #""resolvedGrade":"6B","messageCount":4,"canPost":false,"messages":[]}}"#
        let decoded = try DocumentDecoder.decode(GradeDiscussionAnswer.self, from: Data(closed.utf8))
        #expect(decoded.discussion?.moved == true && decoded.discussion?.canPost == false)
    }

    @Test func aMessageIsReportedAsADisputeMessage() {
        #expect(ReportKind.disputeMessage.rawValue == "DisputeMessage")
        #expect(ReportKind.disputeMessage.hidesWhenReported)
    }

    @Test func theEmptyAuthorIdIsNobody() throws {
        let json = #"{"id":"\#(message.uuidString)","authorId":"00000000-0000-0000-0000-000000000000","#
            + #""authorName":"Climber","hasAvatar":false,"isDecider":false,"text":"Hi","#
            + #""createdAt":"2026-12-20T11:00:00.250Z","canDelete":false}"#
        let decoded = try DocumentDecoder.decode(GradeDiscussionMessage.self, from: Data(json.utf8))
        #expect(decoded.authorId == nil)
    }

    @Test func theLimitCountsAsTheInstanceDoes() async {
        let answer = open
        let (discussion, service, _) = model { _ in (200, Data(answer.utf8)) }
        await discussion.load(service, lap: 1)
        discussion.draft = String(repeating: "😀", count: 600)
        #expect(!discussion.canSend)
        discussion.draft = String(repeating: "a", count: 1024)
        #expect(discussion.canSend)
    }
}

import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The mark writes against the server's documented routes (`docs/companion-api.md`, "Your marks").
struct MarkWriteTests {
    private let wall = UUID()
    private let boulder = UUID(uuidString: "745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e")!

    private func mark(_ action: MarkAction) -> QueuedMark {
        QueuedMark(wallId: wall, boulderId: boulder, action: action)
    }

    @Test func buildsTheDocumentedRequests() {
        let id = "745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e"
        #expect(MarkRequest(mark(.setRating(stars: 4))) == MarkRequest(mark(.setRating(stars: 4))))
        let rating = MarkRequest(mark(.setRating(stars: 4)))
        #expect(rating.method == "POST" && rating.path == "/api/v1/me/ratings")
        #expect(rating.body == ["boulderId": .string(id), "stars": .number(4)])
        let cleared = MarkRequest(mark(.setRating(stars: nil)))
        #expect(cleared.method == "DELETE" && cleared.path == "/api/v1/me/ratings/\(id)" && cleared.body == nil)
        #expect(MarkRequest(mark(.setFavorite(false))).body?["favorite"] == .bool(false))
        #expect(MarkRequest(mark(.setProject(true))).path == "/api/v1/me/projects")
        let request = UUID()
        let comment = MarkRequest(mark(.addComment(text: "Heel!", requestId: request)))
        #expect(comment.body?["clientRequestId"] == .string(WallPaths.id(request)))
        let attempt = MarkRequest(mark(.logAttempt(type: .flash, requestId: request, at: .now)))
        #expect(attempt.path == "/api/v1/me/attempts" && attempt.body?["type"] == .string("Flash"))
    }

    @Test func readsTheAnswers() {
        let refusal = { (permanent: Bool) in Data(#"{"message":"No.","permanent":\#(permanent)}"#.utf8) }
        #expect(HTTPMarkWriter.outcome(status: 200, body: Data()) == .applied)
        let terms = Data(#"{"message":"Agree to the community rules to post.","permanent":false,"code":"terms-not-accepted"}"#.utf8)
        #expect(HTTPMarkWriter.outcome(status: 403, body: terms) == .needsTerms)
        let oldTerms = Data(#"{"message":"Agree to the community rules to post.","permanent":true,"code":"terms-not-accepted"}"#.utf8)
        #expect(HTTPMarkWriter.outcome(status: 403, body: oldTerms) == .needsTerms)
        #expect(HTTPMarkWriter.outcome(status: 400, body: refusal(true)) == .permanent("No."))
        #expect(HTTPMarkWriter.outcome(status: 500, body: refusal(false)) == .retry)
        #expect(HTTPMarkWriter.outcome(status: 404, body: Data(#"{"message":"Boulder not found"}"#.utf8))
            == .permanent("Boulder not found"))
        #expect(HTTPMarkWriter.outcome(status: 429, body: Data()) == .retry)
        #expect(HTTPMarkWriter.outcome(status: 403, body: Data()) == .permanent("You can't do this on this boulder."))
    }

    @Test func sendsWithTheDeviceKey() async throws {
        let (session, base) = StubURLProtocol.session { _ in
            (200, Data(#"{"applied":true,"clientRequestId":null,"result":{"favorite":true}}"#.utf8))
        }
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_dev"), session: session)
        #expect(await HTTPMarkWriter(client: client).send(mark(.setFavorite(true))) == .applied)
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_dev")
        let body = try #require(request.httpBody.flatMap { try JSONSerialization.jsonObject(with: $0) as? [String: Any] })
        #expect(body["favorite"] as? Bool == true)
    }

    @Test func a401SignsOut() async {
        let (session, base) = StubURLProtocol.session { _ in (401, Data()) }
        let signedOut = Mutex(false)
        var client = APIClient(baseURL: base, session: session)
        client.onUnauthorized = { signedOut.withLock { $0 = true } }
        #expect(await HTTPMarkWriter(client: client).send(mark(.setProject(true))) == .signedOut)
        #expect(signedOut.withLock { $0 })
    }

    @Test func pendingWritesShowAtOnce() {
        let marks = MineMarks.none.applying([
            mark(.logAttempt(type: .attempt, requestId: UUID(), at: .now)),
            mark(.logAttempt(type: .send, requestId: UUID(), at: .now)),
            mark(.setFavorite(true)), mark(.setProject(true)), mark(.setProject(false)),
        ])
        #expect(marks.tick(for: boulder)?.attempts == 2)
        #expect(marks.isSent(boulder) && !marks.isFlashed(boulder))
        #expect(marks.isFavourite(boulder) && !marks.isProject(boulder))
    }
}

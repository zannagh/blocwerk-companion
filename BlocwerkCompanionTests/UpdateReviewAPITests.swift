import Foundation
import Testing
@testable import Blocwerk

struct UpdateReviewAPITests {
    private let wall = UpdateReviewFixture.wallId
    private let run = UpdateReviewFixture.runId

    private func client(_ handler: @escaping StubURLProtocol.Handler) -> (APIClient, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (APIClient(baseURL: base, session: session), base)
    }

    @Test func theReviewIsReadFromTheRunsRoute() async throws {
        let (client, base) = client { _ in (200, Data(UpdateReviewFixture.json.utf8)) }
        let review = try await client.updateReview(wall, runId: run)
        #expect(review.items.count == 5)
        let path = StubURLProtocol.recorded(for: base).first?.url?.path()
        #expect(path == "/api/walls/\(WallPaths.id(wall))/refresh/\(WallPaths.id(run))/review")
    }

    @Test func aStoppedBatchSaysWhereItStopped() async throws {
        let stopped = #"{"answered":1,"complete":false,"counts":null,"failedKey":"k-2","error":"This hold is no longer part of the update."}"#
        let (client, base) = client { _ in (202, Data(stopped.utf8)) }
        let answered = try await client.answerReview(wall, runId: run, [
            ReviewAnswerItem(key: "k-1", answer: .stillThere), ReviewAnswerItem(key: "k-2", answer: .gone),
        ])
        #expect(answered == ReviewAnswered(answered: 1, complete: false, failedKey: "k-2", error: "This hold is no longer part of the update."))
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.httpMethod == "POST")
        #expect(request.url?.path().hasSuffix("/review/answers") == true)
    }

    @Test func aBatchRefusedWholeIsA409WithWhereItStopped() async throws {
        let stopped = #"{"answered":0,"complete":false,"failedKey":"k-1","error":"Refused."}"#
        let (client, _) = client { _ in (409, Data(stopped.utf8)) }
        let answered = try await client.answerReview(wall, runId: run, [ReviewAnswerItem(key: "k-1", answer: .gone)])
        #expect(answered.answered == 0)
        #expect(answered.failedKey == "k-1")
    }

    @Test func aRefusalWithASentenceCarriesIt() async throws {
        let (client, _) = client { _ in (403, Data(#"{"message":"Updating panels over the API needs a personal API key."}"#.utf8)) }
        await #expect(throws: APIError.rejected(message: "Updating panels over the API needs a personal API key.")) {
            try await client.updateReview(wall, runId: run)
        }
    }

    @Test func aRunNotWaitingForItsReviewIs404() async throws {
        let (client, _) = client { _ in (404, Data(#"{"message":"The update is not waiting for its review."}"#.utf8)) }
        await #expect(throws: APIError.status(404)) {
            try await client.updateReview(wall, runId: run)
        }
    }

    @Test func applyNamesTheVersionAndReadsARefusal() async throws {
        let refused = #"{"error":"The summary changed.","status":4,"currentDecisionsVersion":"v-42"}"#
        let (client, base) = client { request in
            request.url?.path().hasSuffix("/apply") == true ? (409, Data(refused.utf8)) : (404, Data())
        }
        let outcome = try await client.applyUpdate(wall, runId: run, decisionsVersion: "v-41")
        #expect(outcome == .refused(message: "The summary changed.", currentVersion: "v-42", status: 4))
        let body = try #require(StubURLProtocol.recorded(for: base).first?.httpBody)
        #expect(try JSONDecoder().decode([String: String].self, from: body) == ["decisionsVersion": "v-41"])
    }

    @Test func anAcceptedApplyIsAccepted() async throws {
        let (client, _) = client { _ in (202, Data(#"{"refreshId":"0b7a3c1e-2d4f-4a6b-8c9d-0e1f2a3b4c5d","decisionsVersion":"v-41"}"#.utf8)) }
        #expect(try await client.applyUpdate(wall, runId: run, decisionsVersion: "v-41") == .accepted)
    }

    @Test func recheckSaysWhetherTheCheckRuns() async throws {
        let (client, _) = client { _ in (202, Data(#"{"pending":true}"#.utf8)) }
        #expect(try await client.recheckUpdate(wall, runId: run))
    }

    @Test func aSignedOutDeviceIsUnauthorized() async throws {
        let (client, _) = client { _ in (401, Data()) }
        await #expect(throws: APIError.unauthorized) {
            try await client.discardUpdate(wall, runId: run)
        }
    }

    @Test func theCropPathKeepsTheKeySafe() {
        #expect(APIClient.reviewCropPath(run, key: "c-abc", view: .old) == "/api/refreshes/\(WallPaths.id(run))/review/c-abc/old")
        #expect(APIClient.reviewCropPath(run, key: "a/b", view: .new).hasSuffix("/review/a%2Fb/new"))
    }
}

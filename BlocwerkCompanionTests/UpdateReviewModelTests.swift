import Foundation
import Synchronization
import Testing
@testable import Blocwerk

@MainActor
struct UpdateReviewModelTests {
    private let unsure = "c-3e4f5a6b-7c8d-4e9f-8a0b-1c2d3e4f5a6b"
    private let notFound = "k-aaaaaaaa-0000-4000-8000-000000000002"

    /// A review whose answer writes answer `write` (status, body); every read answers the fixture.
    private func model(write: @escaping @Sendable () -> (Int, Data)) -> (UpdateReviewModel, APIClient, URL) {
        let (session, base) = StubURLProtocol.session { request in
            request.httpMethod == "POST" ? write() : (200, Data(UpdateReviewFixture.json.utf8))
        }
        let model = UpdateReviewModel(wallId: UpdateReviewFixture.wallId, runId: UpdateReviewFixture.runId)
        return (model, APIClient(baseURL: base, session: session), base)
    }

    private func settled(_ model: UpdateReviewModel) async {
        for _ in 0..<200 where model.isSending {
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    private func posts(_ base: URL) -> [String] {
        StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "POST" }.compactMap { request in
            request.httpBody.flatMap { String(data: $0, encoding: .utf8) }
        }
    }

    @Test func anAnswerShowsAtOnceTurnsTheDeckAndIsWritten() async throws {
        let (model, client, base) = model { (202, Data(#"{"answered":1,"complete":true}"#.utf8)) }
        await model.load(client)
        model.show(group: .notFound)
        let item = try #require(model.current)
        model.answer(item, .gone, client: client)
        #expect(model.board?.item(notFound)?.answer == .gone)
        #expect(model.lastAnswered?.key == notFound)
        await settled(model)
        let sent = try #require(posts(base).first.map { Data($0.utf8) })
        #expect(try JSONDecoder().decode([String: [ReviewAnswerItem]].self, from: sent) == ["answers": [ReviewAnswerItem(key: notFound, answer: .gone)]])
        #expect(posts(base).count == 1)
        #expect(model.pending.isIdle)
    }

    @Test func anAnswerNotSentIsKeptForRetryAndShownAsGiven() async throws {
        let (model, client, base) = model { (500, Data()) }
        await model.load(client)
        let item = try #require(model.current)
        model.answer(item, .keep, client: client)
        await settled(model)
        #expect(model.pending.unsaved == [ReviewAnswerItem(key: unsure, answer: .keep)])
        #expect(model.board?.item(unsure)?.answer == .keep)
        #expect(model.isWriting)
        model.retry(client: client)
        await settled(model)
        #expect(posts(base).count == 2)
    }

    @Test func anAnswerTheServerRefusedGoesBackAndSaysWhy() async throws {
        let stopped = #"{"answered":0,"complete":false,"failedKey":"\#(unsure)","error":"This hold is no longer part of the update."}"#
        let (model, client, _) = model { (409, Data(stopped.utf8)) }
        await model.load(client)
        let item = try #require(model.current)
        model.answer(item, .keep, client: client)
        await settled(model)
        #expect(model.board?.item(unsure)?.answer == nil)
        #expect(model.failure == "1 answer not saved: This hold is no longer part of the update.")
        #expect(model.pending.isIdle)
    }

    @Test func undoBringsTheItemBackOnTheDeck() async throws {
        let (model, client, _) = model { (202, Data(#"{"answered":1,"complete":true}"#.utf8)) }
        await model.load(client)
        let item = try #require(model.current)
        model.answer(item, .keep, client: client)
        #expect(model.current == nil)
        model.answer(try #require(model.board?.item(unsure)), .undo, client: client)
        #expect(model.current?.key == unsure)
        #expect(model.lastAnswered == nil)
        await settled(model)
    }

    @Test func skipTurnsToTheNextItemAndComesRound() async throws {
        let (model, client, _) = model { (202, Data()) }
        await model.load(client)
        model.show(panel: UpdateReviewFixture.centre)
        model.show(group: .unsure)
        model.skip() // a single item: nothing to turn to
        #expect(model.current?.key == unsure)
    }

    @Test func answeringAllAsksTheServerForTheShownGroupAndPanel() async throws {
        let (model, client, base) = model { (202, Data(#"{"answered":1,"complete":true}"#.utf8)) }
        await model.load(client)
        model.show(panel: UpdateReviewFixture.left)
        await model.acceptAll(client: client)
        let body = try #require(posts(base).first)
        #expect(body.contains(#""group":"leftOut""#))
        #expect(body.contains(UpdateReviewFixture.left.uuidString.lowercased()) || body.contains(UpdateReviewFixture.left.uuidString))
        #expect(!model.isWriting)
    }

    @Test func aRunNotWaitingForItsReviewSaysSo() async {
        let (session, base) = StubURLProtocol.session { _ in (404, Data()) }
        let model = UpdateReviewModel(wallId: UpdateReviewFixture.wallId, runId: UpdateReviewFixture.runId)
        await model.load(APIClient(baseURL: base, session: session))
        #expect(model.board == nil)
        #expect(model.failure == "The update is not waiting for its review any more. Pull to read it again.")
    }
}

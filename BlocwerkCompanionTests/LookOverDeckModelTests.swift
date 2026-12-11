import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct LookOverDeckModelTests {
    nonisolated private static let state =
        #"{"pending":true,"openFindings":1,"canLookOver":true,"bouldersMarked":0,"moreBoulders":0,"missingHolds":0}"#
    nonisolated private static let findings = #"{"state":\#(state),"findings":[\#(LookOverDeckTests.findingJSON)]}"#

    private func model(write: Int, body: String = state) -> (LookOverDeckModel, APIClient, URL) {
        model { _ in (write, Data(body.utf8)) }
    }

    /// Reads answer the findings; writes (POST) answer what `post` says.
    private func model(post: @escaping StubURLProtocol.Handler) -> (LookOverDeckModel, APIClient, URL) {
        let (session, base) = StubURLProtocol.session { request in
            request.httpMethod == "POST" ? post(request) : (200, Data(Self.findings.utf8))
        }
        return (LookOverDeckModel(wallId: UpdateReviewFixture.wallId), APIClient(baseURL: base, session: session), base)
    }

    private func posted(_ base: URL) -> [URLRequest] {
        StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "POST" }
    }

    @Test func anAnswerNamesTheBouldersAsReadAndReadsTheFindingsAgain() async throws {
        let (model, client, base) = model(write: 200)
        await model.load(client)
        let finding = try #require(model.current)
        await model.answer(finding, .useNewHold, client: client)
        let request = try #require(posted(base).first)
        #expect(request.url?.path().hasSuffix("/findings/\(WallPaths.id(finding.id))/answer") == true)
        let body = try #require(request.httpBody.flatMap { String(data: $0, encoding: .utf8) })
        #expect(body.contains(#""answer":"UseNewHold""#))
        #expect(body.contains("BBBBBBBB-0000-4000-8000-000000000001"))
        #expect(StubURLProtocol.recorded(for: base).count == 3)
        #expect(model.failure == nil)
    }

    @Test func aRefusalSaysWhyAndKeepsTheFindingOnTheDeck() async throws {
        let (model, client, _) = model(write: 409, body: #"{"message":"Other boulders use this hold by now."}"#)
        await model.load(client)
        let finding = try #require(model.current)
        await model.answer(finding, .removeHold, client: client)
        #expect(model.failure == "Other boulders use this hold by now.")
        #expect(model.current?.id == finding.id)
    }

    @Test func finishingWithFindingsOpenLeavesThemOpen() async throws {
        let (model, client, base) = model(write: 200)
        await model.load(client)
        await model.finish(client: client)
        #expect(model.isFinished)
        let body = try #require(posted(base).first?.httpBody)
        #expect(try JSONDecoder().decode([String: Bool].self, from: body) == ["leaveOpen": true])
    }

    @Test func undoTakesTheAnswerBackAndShowsTheFindingAgain() async throws {
        let (model, client, base) = model(write: 200)
        await model.load(client)
        let finding = try #require(model.current)
        await model.answer(finding, .useNewHold, client: client)
        #expect(model.lastId == finding.id)
        await model.undo(finding, client: client)
        #expect(posted(base).last?.url?.path().hasSuffix("/findings/\(WallPaths.id(finding.id))/undo") == true)
        #expect(model.lastId == nil)
        #expect(model.current?.id == finding.id)
    }

    @Test func aRefusedUndoKeepsTheAnswerToTakeBack() async throws {
        let (model, client, _) = model { request in
            request.url?.path().hasSuffix("/undo") == true
                ? (409, Data(#"{"message":"The answer changed the wall by now."}"#.utf8)) : (200, Data(Self.state.utf8))
        }
        await model.load(client)
        let finding = try #require(model.current)
        await model.answer(finding, .useNewHold, client: client)
        await model.undo(finding, client: client)
        #expect(model.failure == "The answer changed the wall by now.")
        #expect(model.lastId == finding.id)
    }

    @Test(.timeLimit(.minutes(1))) func aWriteWhileAnotherRunsSendsNothingAndChangesNothing() async throws {
        let (model, client, base) = model { _ in
            Thread.sleep(forTimeInterval: 0.3)
            return (200, Data(Self.state.utf8))
        }
        await model.load(client)
        let finding = try #require(model.current)
        let first = Task { await model.answer(finding, .useNewHold, client: client) }
        while !model.isBusy {
            await Task.yield()
        }
        await model.undo(finding, client: client)
        await model.finish(client: client)
        #expect(!model.isFinished)
        await first.value
        #expect(posted(base).count == 1)
        #expect(model.lastId == finding.id)
        #expect(!model.isFinished)
    }
}

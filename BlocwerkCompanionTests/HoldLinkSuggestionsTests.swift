import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The 3D link suggestions: the answer as the instance sends it, the routes, and the hint's model.
@MainActor
struct HoldLinkSuggestionsTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    private let json = Data(#"""
        {"suggestions":[{"a":{"holdId":"7d000000-0000-4000-8000-000000000001","panelId":"7d000000-0000-4000-8000-0000000000a1",
        "panelName":"Left panel","x":0.91,"y":0.4,"radius":0.01,"color":"red"},
        "b":{"holdId":"7d000000-0000-4000-8000-000000000002","panelId":"7d000000-0000-4000-8000-0000000000a2",
        "panelName":"Right panel","x":0.08,"y":0.41,"radius":0.012,"color":null},"distanceMm":12.4}]}
        """#.utf8)

    private func suggestion(distance: Double = 12.4) throws -> HoldLinkSuggestion {
        let first = try #require(try JSONDecoder().decode(HoldLinkSuggestions.self, from: json).suggestions.first)
        return HoldLinkSuggestion(a: first.a, b: first.b, distanceMm: distance)
    }

    @Test func theAnswerDecodesAndReadsAsTheWebWordsIt() throws {
        let decoded = try JSONDecoder().decode(HoldLinkSuggestions.self, from: json)
        let first = try #require(decoded.suggestions.first)
        #expect(first.a.panelName == "Left panel" && first.b.color == nil && first.a.radius == 0.01)
        #expect(first.panels == "Left panel and right panel")
        #expect(first.apart == "1 cm")
        #expect(try suggestion(distance: 6).apart == "Less than 1 cm")
        #expect(try suggestion(distance: 236).apart == "24 cm")
        #expect(try JSONDecoder().decode(HoldLinkSuggestions.self, from: JSONEncoder().encode(decoded)) == decoded)
    }

    @Test func linkAndRejectPostThePairToTheirRoutes() async throws {
        let (session, base) = StubURLProtocol.session { [json] _ in (200, json) }
        let client = APIClient(baseURL: base, session: session)
        let pair = try suggestion()
        #expect(try await client.holdLinkSuggestions(wall).count == 1)
        _ = try await client.linkSuggestion(wall, pair)
        _ = try await client.rejectSuggestion(wall, pair)
        let requests = StubURLProtocol.recorded(for: base)
        #expect(requests.map(\.httpMethod) == ["GET", "POST", "POST"])
        #expect(requests[0].url?.path() == "/api/v1/walls/5c97d764-de30-4729-876a-057113711c6a/hold-link-suggestions")
        #expect(requests[1].url?.path().hasSuffix("/hold-link-suggestions/link") == true)
        #expect(requests[2].url?.path().hasSuffix("/hold-link-suggestions/reject") == true)
        let body = try JSONDecoder().decode(HoldLinkRequest.self, from: try #require(requests[1].httpBody))
        #expect(body == HoldLinkRequest(holdAId: pair.a.holdId, holdBId: pair.b.holdId))
    }

    @Test func theHintCountsLinksAndSaysWhyALinkWasRefused() async throws {
        let pair = try suggestion()
        let pending = Mutex([pair])
        let model = HoldLinkSuggestionsModel(source: HoldLinkSuggestionSource(
            list: { pending.withLock { $0 } },
            link: { _ in throw APIError.rejected(message: "This suggestion is out of date. Close the list and open it again.") },
            reject: { done in pending.withLock { $0.removeAll { $0 == done }; return $0 } }))
        await model.load()
        #expect(model.showsHint && model.hintText == "1 hold seems to appear on two photos without a link.")

        #expect(await model.link(pair) == false)
        #expect(model.failure?.hasPrefix("This suggestion is out of date") == true && model.suggestions == [pair])

        await model.reject(pair)
        #expect(model.failure == nil && model.suggestions.isEmpty && !model.showsHint)
    }

    @Test func anInstanceWithoutTheRouteShowsNoHint() async {
        let model = HoldLinkSuggestionsModel(source: HoldLinkSuggestionSource(
            list: { throw APIError.status(404) }, link: { _ in [] }, reject: { _ in [] }))
        await model.load()
        #expect(!model.showsHint)
        model.isDismissed = true
        #expect(!model.showsHint)
    }

    @Test func aSavedAnswerWithoutTheListComesBackAsNil() async throws {
        let (session, base) = StubURLProtocol.session { _ in (204, Data()) }
        let client = APIClient(baseURL: base, session: session)
        #expect(try await client.rejectSuggestion(wall, try suggestion()) == nil)
        #expect(StubURLProtocol.recorded(for: base).map(\.httpMethod) == ["POST"])
    }

    @Test func aSavedLinkIsDoneEvenWhenTheListCannotBeReadAfterIt() async throws {
        let pair = try suggestion()
        let reads = Mutex(0)
        let model = HoldLinkSuggestionsModel(source: HoldLinkSuggestionSource(
            list: {
                let read = reads.withLock { $0 += 1; return $0 }
                guard read == 1 else { throw APIError.status(500) }
                return [pair]
            },
            link: { _ in nil },
            reject: { _ in nil }))
        await model.load()

        #expect(await model.link(pair))
        #expect(model.failure == nil && model.suggestions.isEmpty && reads.withLock { $0 } == 2)
    }

    @Test func aSecondTapWhileOneIsSentDoesNothing() async throws {
        let pair = try suggestion()
        let calls = Mutex(0)
        let gate = AsyncGate()
        let model = HoldLinkSuggestionsModel(source: HoldLinkSuggestionSource(
            list: { [pair] },
            link: { _ in
                calls.withLock { $0 += 1 }
                await gate.wait()
                return []
            },
            reject: { _ in [] }))
        await model.load()
        let first = Task { await model.link(pair) }
        await gate.requested()
        #expect(model.isBusy)
        #expect(await model.link(pair) == false)
        gate.release()
        #expect(await first.value)
        #expect(calls.withLock { $0 } == 1)
    }
}

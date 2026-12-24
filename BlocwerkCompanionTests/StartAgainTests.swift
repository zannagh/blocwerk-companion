import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// Emptying a wall that only its first scan made, as the device routes have it.
@MainActor
struct StartAgainTests {
    private let wall = UUID()
    private let scan = UUID()

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (HTTPStartAgainService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (HTTPStartAgainService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_k"), session: session)), base)
    }

    private func posts(_ base: URL) -> [URLRequest] {
        StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "POST" }
    }

    private func json(stopped: String? = nil, angle: Int? = 30) -> Data {
        Data("""
        {"offer":{"scanId":"\(scan)","panels":2,"holds":1204,"angle":\(angle.map(String.init) ?? "null"),
        "stopped":\(stopped.map { "\"\($0)\"" } ?? "null")}}
        """.utf8)
    }

    @Test func emptiesTheWallOnceForOneAnswer() async throws {
        let body = json()
        let isEmpty = Mutex(false)
        let (service, base) = service { request in
            if request.httpMethod == "POST" {
                isEmpty.withLock { $0 = true }
                return (204, Data())
            }
            return (200, isEmpty.withLock { $0 } ? Data("{\"offer\":null}".utf8) : body)
        }
        let model = StartAgainModel(wallId: wall)
        await model.load(from: service)
        #expect(model.offer?.holds == 1204)
        #expect(model.asked == nil)
        await model.ask(with: service)
        let asked = try #require(model.asked)
        #expect(posts(base).isEmpty)
        #expect(await model.startAgain(asked, with: service))
        #expect(model.asked == nil && model.offer == nil)
        #expect(model.isShown)
        let sent = try #require(posts(base).first)
        #expect(posts(base).count == 1)
        #expect(sent.url?.path() == "/api/v1/walls/\(WallPaths.id(wall))/start-again")
        #expect(try JSONDecoder().decode([String: String].self, from: sent.httpBody ?? Data()) == ["scanId": WallPaths.id(scan)])
    }

    @Test func aDismissedQuestionSendsNothing() async {
        let body = json()
        let (service, base) = service { _ in (200, body) }
        let model = StartAgainModel(wallId: wall)
        await model.ask(with: service)
        #expect(model.asked != nil)
        model.dismiss()
        #expect(model.asked == nil)
        #expect(posts(base).isEmpty)
    }

    /// Somebody set a boulder since the card was read: the reason is shown and nothing is asked.
    @Test func theQuestionIsAboutAFreshOffer() async {
        let before = json()
        let after = json(stopped: "Somebody has set a boulder.")
        let reads = Mutex(0)
        let (service, _) = service { _ in (200, reads.withLock { $0 += 1; return $0 } == 1 ? before : after) }
        let model = StartAgainModel(wallId: wall)
        await model.load(from: service)
        await model.ask(with: service)
        #expect(model.asked == nil)
        #expect(model.offer?.stopped == "Somebody has set a boulder.")
    }

    /// A second request would empty a wall that was made anew: after a lost answer only the offer is read.
    @Test func aLostAnswerIsNeverSentAgain() async throws {
        let body = json()
        let (service, base) = service { $0.httpMethod == "GET" ? (200, body) : (502, Data()) }
        let model = StartAgainModel(wallId: wall)
        await model.ask(with: service)
        #expect(await model.startAgain(try #require(model.asked), with: service))
        #expect(posts(base).count == 1)
        #expect(model.asked == nil)
        #expect(model.message == WallTakeBackError.noAnswer)
    }

    @Test func onlyTheServersOwnErrorSaysThatItFailed() {
        #expect(WallTakeBackError.message(for: APIError.status(500), failed: "It failed.") == "It failed.")
        #expect(WallTakeBackError.message(for: APIError.status(504), failed: "It failed.") == WallTakeBackError.noAnswer)
        #expect(WallTakeBackError.message(for: URLError(.timedOut), failed: "It failed.") == WallTakeBackError.noAnswer)
    }

    @Test func aRefusalIsShownInItsWords() async throws {
        let body = json()
        let (service, _) = service { $0.httpMethod == "GET" ? (200, body) : (409, Data("{\"message\":\"Not any more.\"}".utf8)) }
        let model = StartAgainModel(wallId: wall)
        await model.ask(with: service)
        _ = await model.startAgain(try #require(model.asked), with: service)
        #expect(model.message == "Not any more.")
    }

    @Test func whereItIsNotOfferedThereIsNoCard() async {
        let body = json()
        for (status, data) in [(403, Data()), (404, Data()), (200, Data("{\"offer\":null}".utf8))] {
            let reads = Mutex(0)
            let (service, _) = service { _ in reads.withLock { $0 += 1; return $0 } == 1 ? (status, data) : (200, body) }
            let model = StartAgainModel(wallId: wall)
            await model.load(from: service)
            #expect(!model.isShown)
            await model.load(from: service)
            #expect(model.isShown)
        }
    }

    @Test func theWordsAreTheWebsites() {
        let offer = StartAgainOffer(scanId: scan, panels: 1, holds: 1204, angle: 30, stopped: nil)
        #expect(StartAgainText.consequence(offer) == "It loses its 3D model, 1 photo and 1,204 holds. Changes you made to its holds are "
            + "lost too. Its angle is 30° again. This cannot be undone.")
    }
}

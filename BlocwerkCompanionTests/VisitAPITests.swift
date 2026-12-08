import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct VisitAPITests {
    private let token = "AbCdEfGhIjKlMnOpQrStUvWxYz0123456789-_abcde"
    private let open = #"{"state":"Open","wallId":null,"wallName":"The Attic","expiresAt":"2026-12-09T10:00:00+00:00","antiforgery":{"header":"X-Blocwerk-Antiforgery","token":"af-1"}}"#

    @Test func readsThenStartsWithTheClaimAndTheAntiforgeryHeader() async throws {
        let wall = "5c97d764-de30-4729-876a-057113711c6a"
        let (session, base) = StubURLProtocol.session { [open] request in
            request.url?.path().hasSuffix("/start") == true
                ? (200, Data(#"{"state":"GoToWall","wallId":"\#(wall)","wallName":"The Attic","expiresAt":"2026-12-09T10:00:00+00:00"}"#.utf8))
                : (200, Data(open.utf8))
        }
        let defaults = try #require(UserDefaults(suiteName: "visit-\(UUID().uuidString)"))
        let model = VisitModel(
            link: VisitLink(token: token, origin: base, signedIn: false), api: VisitAPI(origin: base, session: session),
            claims: VisitClaims(defaults: defaults))
        await model.load()
        guard case .landing(let landing) = model.phase else {
            Issue.record("no landing")
            return
        }
        #expect(VisitTexts.title(landing) == "You're invited to visit The Attic")
        await model.start()
        #expect(model.phase == .visiting(wallId: UUID(uuidString: wall)!, until: landing.expiresAt))
        let start = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(start.url?.path() == "/api/v1/visit/\(token)/start")
        #expect(start.httpMethod == "POST")
        #expect(start.value(forHTTPHeaderField: "X-Blocwerk-Antiforgery") == "af-1")
        let body = try #require(try JSONSerialization.jsonObject(with: start.httpBody ?? Data()) as? [String: String])
        #expect(body["claim"] == VisitClaims(defaults: defaults).claim(for: token).uuidString.lowercased())
    }

    @Test func aRefusedStartShowsTheStateItIsIn() async throws {
        let (session, base) = StubURLProtocol.session { [open] request in
            request.url?.path().hasSuffix("/start") == true
                ? (409, Data(#"{"state":"Used","wallId":null,"wallName":null,"expiresAt":null}"#.utf8))
                : (200, Data(open.utf8))
        }
        let model = VisitModel(link: VisitLink(token: token, origin: base, signedIn: false), api: VisitAPI(origin: base, session: session))
        await model.load()
        await model.start()
        guard case .landing(let answer) = model.phase else {
            Issue.record("not a landing")
            return
        }
        #expect(answer.state == .used)
        #expect(VisitTexts.title(answer) == "This invitation was already used")
    }

    @Test func anUnknownStateReadsAsInvalidAndTheGuestStaysOnTheInstance() throws {
        let answer = try DocumentDecoder.decode(VisitLinkResponse.self, from: Data(#"{"state":"Later","wallId":null,"wallName":null,"expiresAt":null}"#.utf8))
        #expect(answer.state == .invalid)
        let origin = URL(string: "https://blocwerk.app")!
        #expect(VisitNavigationDelegate.allows(URL(string: "https://blocwerk.app/walls/x")!, origin: origin))
        #expect(!VisitNavigationDelegate.allows(URL(string: "https://evil.example/walls/x")!, origin: origin))
        #expect(!VisitNavigationDelegate.allows(URL(string: "http://blocwerk.app/walls/x")!, origin: origin))
    }
}

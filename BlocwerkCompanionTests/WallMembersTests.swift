import Foundation
import Synchronization
import Testing
@testable import Blocwerk

@MainActor
struct WallMembersTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (APIWallMembersService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (APIWallMembersService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_x"), session: session)), base)
    }

    @Test func decodesTheMembersInJoinOrder() async throws {
        let body = """
        [{"userId":"6b1b0c2e-1111-4a6f-9c11-0000000000aa","name":"Alex","avatarUrl":"/api/users/6b1b0c2e-1111-4a6f-9c11-0000000000aa/avatar","role":"Admin","isOwner":true,"joinedAt":"2025-01-01T10:00:00.5+00:00"},
         {"userId":"6b1b0c2e-1111-4a6f-9c11-0000000000ab","name":"Sam","avatarUrl":null,"role":"Member","isOwner":false,"joinedAt":"2025-02-01T10:00:00+00:00"}]
        """
        let (service, base) = service { _ in (200, Data(body.utf8)) }
        let members = try await service.members(of: wall)
        #expect(members.map(\.name) == ["Alex", "Sam"])
        #expect(members.map(\.badge) == ["Owner", "Member"])
        #expect(StubURLProtocol.recorded(for: base).first?.url?.path() == "/api/v1/walls/\(wall.uuidString.lowercased())/members")
    }

    @Test func makesAnInviteAndAVisitorLink() async throws {
        let (service, base) = service { request in
            let kind = request.url?.path().contains("invite") == true ? "join" : "visit"
            return (200, Data(#"{"token":"abcdefgh12","url":"https://x.test/\#(kind)/abcdefgh12","expiresAt":null}"#.utf8))
        }
        let invite = try await service.inviteLink(for: wall)
        let visit = try await service.visitLink(for: wall)
        #expect(invite.url.absoluteString == "https://x.test/join/abcdefgh12")
        #expect(visit.url.absoluteString == "https://x.test/visit/abcdefgh12")
        let paths = StubURLProtocol.recorded(for: base).map { $0.url?.path() }
        #expect(paths == ["/api/v1/walls/\(wall.uuidString.lowercased())/invite-link", "/api/v1/walls/\(wall.uuidString.lowercased())/visit-links"])
        #expect(StubURLProtocol.recorded(for: base).allSatisfy { $0.httpMethod == "POST" })
    }

    @Test func joinsWithATokenAndSaysWhatItJoined() async throws {
        let (service, base) = service { _ in (200, Data(#"{"wallId":"5c97d764-de30-4729-876a-057113711c6a","name":"Home"}"#.utf8)) }
        let joined = try await service.join(token: "abcdefgh12")
        #expect(joined == JoinedWall(wallId: wall, name: "Home"))
        #expect(StubURLProtocol.recorded(for: base).first?.url?.path() == "/api/v1/join/abcdefgh12")
    }

    private let active = URL(string: "https://blocwerk.app")!
    private let known = [URL(string: "https://blocwerk.app")!, URL(string: "https://experimental.blocwerk.app")!]

    @Test func parsesPastedAndOpenedInviteLinks() {
        #expect(InviteLinkParser.parse("https://blocwerk.app/join/abcdefgh12") == InviteLink(token: "abcdefgh12", host: "blocwerk.app"))
        #expect(InviteLinkParser.parse("  https://Blocwerk.App/join/abc_def-123?x=1 \n") == InviteLink(token: "abc_def-123", host: "blocwerk.app"))
        #expect(InviteLinkParser.parse("blocwerk-companion://join/abcdefgh12") == InviteLink(token: "abcdefgh12", host: nil))
        #expect(InviteLinkParser.parse("abcdefgh12") == InviteLink(token: "abcdefgh12", host: nil))
        #expect(InviteLinkParser.parse("https://blocwerk.app/visit/abcdefgh12") == nil)
        #expect(InviteLinkParser.parse("http://blocwerk.app/join/abcdefgh12") == nil)
        #expect(InviteLinkParser.parse("blocwerk-companion://auth?code=abcdefgh12") == nil)
        #expect(InviteLinkParser.parse("short") == nil)
        #expect(InviteLinkParser.parse("has spaces in it") == nil)
        #expect(InviteLinkParser.parse("") == nil)
    }

    @Test func aTokenIsAsciiOnly() {
        #expect(InviteLinkParser.parse("abcdefgh\u{0430}2") == nil)  // a Cyrillic "a"
        #expect(InviteLinkParser.parse("abcdefghé2") == nil)
        #expect(InviteLinkParser.parse("abcdefgh١٢") == nil)  // Arabic-Indic digits
    }

    @Test func aWebLinkIsUsedOnlyOnTheInstanceItNames() {
        let own = InviteLink(token: "abcdefgh12", host: "blocwerk.app")
        let other = InviteLink(token: "abcdefgh12", host: "experimental.blocwerk.app")
        let stranger = InviteLink(token: "abcdefgh12", host: "evil.example")
        let bare = InviteLink(token: "abcdefgh12", host: nil)
        #expect(InviteDecision.decide(for: own, active: active, known: known) == .join)
        #expect(InviteDecision.decide(for: bare, active: active, known: known) == .join)
        #expect(InviteDecision.decide(for: other, active: active, known: known) == .switchTo(known[1]))
        #expect(InviteDecision.decide(for: stranger, active: active, known: known) == .refuse(host: "evil.example"))
    }

    @Test func aPastedLinkForAnotherInstanceNeverJoinsHere() async {
        let model = JoinWallModel()
        let joined = await model.join(
            "https://evil.example/join/abcdefgh12", service: FixtureWallMembersService(), active: active, known: known)
        #expect(joined == nil)
        #expect(model.notice?.contains("evil.example") == true)
        #expect(model.pending == nil)
    }

    @Test func aPastedLinkForAKnownOtherInstanceAsksToSwitch() async {
        let model = JoinWallModel()
        let joined = await model.join(
            "https://experimental.blocwerk.app/join/abcdefgh12", service: FixtureWallMembersService(), active: active, known: known)
        #expect(joined == nil)
        #expect(model.pending?.token == "abcdefgh12" && model.pending?.switchTo == known[1] && model.pending?.origin == known[1])
    }

    @Test func aBadLinkIsRefusedBeforeAnyRequest() async {
        let model = JoinWallModel()
        let result = await model.join("not a link", service: FixtureWallMembersService(), active: active, known: known)
        #expect(result == nil)
        #expect(model.notice == "That is not an invite link.")
    }

    @Test func aDeadInviteLinkSaysSo() async {
        let (service, _) = service { _ in (404, Data()) }
        let model = JoinWallModel()
        let result = await model.join("https://blocwerk.app/join/abcdefgh12", service: service, active: active, known: known)
        #expect(result == nil)
        #expect(model.notice == "This invite link does not work any more. Ask for a new one.")
    }

    @Test func joiningClearsTheFieldAndReturnsTheWall() async {
        let model = JoinWallModel()
        model.text = "https://blocwerk.app/join/abcdefgh12"
        let joined = await model.join(model.text, service: FixtureWallMembersService(), active: active, known: known)
        #expect(joined?.name == "Home Wall")
        #expect(model.text.isEmpty)
        #expect(model.notice == nil)
    }

    @Test func anOpenedLinkWaitsForTheMembersYesAcrossASignIn() {
        let model = JoinWallModel()
        model.receive(URL(string: "blocwerk-companion://join/abcdefgh12")!, active: active, known: known, signedIn: false)
        #expect(model.pending?.token == "abcdefgh12" && model.pending?.openedBeforeSignIn == true && model.pending?.origin == active)
        model.receive(URL(string: "blocwerk-companion://auth?code=zzzzzzzzzz")!, active: active, known: known, signedIn: true)
        #expect(model.pending?.token == "abcdefgh12")
        model.dismissPending()
        model.receive(URL(string: "https://blocwerk.app/join/abcdefgh34")!, active: active, known: known, signedIn: true)
        #expect(model.pending?.token == "abcdefgh34" && model.pending?.openedBeforeSignIn == false && model.pending?.switchTo == nil)
    }

    @Test func anOpenedLinkForAnUnknownInstanceIsRefused() {
        let model = JoinWallModel()
        model.receive(URL(string: "https://evil.example/join/abcdefgh12")!, active: active, known: known, signedIn: true)
        #expect(model.pending == nil)
        #expect(model.notice?.contains("evil.example") == true)
    }

    @Test func thePreviewNamesTheWallWithoutJoining() async throws {
        let (service, base) = service { _ in (200, Data(#"{"wallId":"5c97d764-de30-4729-876a-057113711c6a","name":"Home","memberCount":4}"#.utf8)) }
        let preview = try #require(try await service.preview(token: "abcdefgh12"))
        #expect(preview == JoinPreview(wallId: wall, name: "Home", memberCount: 4))
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.httpMethod == "GET")
        #expect(request.url?.path() == "/api/v1/join/abcdefgh12")
    }

    @Test func noPreviewRouteFallsBackToNamingTheInstance() async throws {
        let (service, _) = service { _ in (404, Data()) }
        #expect(try await service.preview(token: "abcdefgh12") == nil)
        let model = JoinWallModel()
        model.pending = PendingInvite(token: "abcdefgh12")
        await model.loadPreview(service: service, canJoin: true)
        #expect(model.preview == nil)
    }

    @Test func linkFailuresHaveTheirOwnSentences() async {
        #expect(WallLinkActions.message(for: APIError.rateLimited(retryAfter: 90), kind: .visit) == "You have made 20 visitor links this hour. Try again later.")
        #expect(WallLinkActions.message(for: APIError.rateLimited(retryAfter: 30), kind: .invite) == "Too many requests. Try again in 30 seconds.")
        #expect(WallLinkActions.message(for: APIError.rateLimited(retryAfter: nil), kind: .invite) == "Too many requests. Try again in a moment.")
        #expect(WallLinkActions.message(for: APIError.status(403), kind: .invite) == "Only wall members can make this link.")
        #expect(WallLinkActions.message(for: URLError(.timedOut), kind: .invite).hasPrefix("Could not make the invite link."))
    }

    @Test func sharingHandsTheLinkToTheShareSheet() async {
        let actions = WallLinkActions()
        await actions.share(.invite, wallId: wall, service: FixtureWallMembersService())
        #expect(actions.shared?.url.absoluteString == "https://blocwerk.app/join/sampleinvitetoken")
        #expect(actions.working == nil)
    }

    @Test func theMemberListExplainsAStrangerWall() async {
        let (service, _) = service { _ in (404, Data()) }
        let model = WallMembersModel()
        await model.load(wall, from: service)
        guard case .failed(let message) = model.state else {
            Issue.record("not failed")
            return
        }
        #expect(message == "The members are visible to wall members.")
    }

    @Test func anAdminSeesTheRealLinkState() async throws {
        let sha = String(repeating: "b", count: 64)
        let wallId = wall.uuidString.lowercased()
        let list = """
        [{"id":"\(wallId)","name":"Z","memberCount":3,"hasPhoto":false,"photoSha":"\(sha)","role":"Admin","isOwner":true}]
        """
        let (session, base) = StubURLProtocol.session { request in
            switch request.url?.path() {
            case "/api/v1/me/walls": (200, Data(list.utf8))
            case "/api/v1/walls/\(wallId)/hold-links": (200, Data(#"{"panelCount":3,"linkCount":0,"linksFinalized":false}"#.utf8))
            default: (404, Data())
            }
        }
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let http = HTTPWallDataSource(client: APIClient(baseURL: base, session: session), store: ShaFileStore(folder: folder))
        let facts = await http.facts(wall)
        #expect(facts.memberCount == 3)
        #expect(facts.links?.panelCount == 3)
        #expect(facts.links?.showsHint == true)
    }

    @Test func aPlainMemberGetsThePairsButNotTheLinkState() async throws {
        let wallId = wall.uuidString.lowercased()
        let list = #"[{"id":"\#(wallId)","name":"Z","memberCount":3,"hasPhoto":false,"photoSha":null,"role":"Member","isOwner":false}]"#
        let (a, b) = (UUID(), UUID())
        let links = #"{"panelCount":null,"linkCount":null,"linksFinalized":null,"pairs":[["\#(a.uuidString)","\#(b.uuidString)"]]}"#
        let (session, base) = StubURLProtocol.session { request in
            switch request.url?.path() {
            case "/api/v1/me/walls": (200, Data(list.utf8))
            case "/api/v1/walls/\(wallId)/hold-links": (200, Data(links.utf8))
            default: (403, Data())
            }
        }
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let http = HTTPWallDataSource(client: APIClient(baseURL: base, session: session), store: ShaFileStore(folder: folder))
        let facts = await http.facts(wall)
        #expect(facts.links == nil && facts.linkPairs == [[a, b]])
    }
}

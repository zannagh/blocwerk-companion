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

    @Test func parsesPastedAndOpenedInviteLinks() {
        #expect(InviteLinkParser.token(from: "https://blocwerk.app/join/abcdefgh12") == "abcdefgh12")
        #expect(InviteLinkParser.token(from: "  https://blocwerk.app/join/abc_def-123?x=1 \n") == "abc_def-123")
        #expect(InviteLinkParser.token(from: "blocwerk-companion://join/abcdefgh12") == "abcdefgh12")
        #expect(InviteLinkParser.token(from: "abcdefgh12") == "abcdefgh12")
        #expect(InviteLinkParser.token(from: "https://blocwerk.app/visit/abcdefgh12") == nil)
        #expect(InviteLinkParser.token(from: "blocwerk-companion://auth?code=abcdefgh12") == nil)
        #expect(InviteLinkParser.token(from: "short") == nil)
        #expect(InviteLinkParser.token(from: "has spaces in it") == nil)
        #expect(InviteLinkParser.token(from: "") == nil)
    }

    @Test func aBadLinkIsRefusedBeforeAnyRequest() async {
        let model = JoinWallModel()
        let result = await model.join("not a link", service: FixtureWallMembersService())
        #expect(result == nil)
        #expect(model.notice == "That is not an invite link.")
    }

    @Test func aDeadInviteLinkSaysSo() async {
        let (service, _) = service { _ in (404, Data()) }
        let model = JoinWallModel()
        let result = await model.join("https://x.test/join/abcdefgh12", service: service)
        #expect(result == nil)
        #expect(model.notice == "This invite link does not work any more. Ask for a new one.")
    }

    @Test func joiningClearsTheFieldAndReturnsTheWall() async {
        let model = JoinWallModel()
        model.text = "https://x.test/join/abcdefgh12"
        let joined = await model.join(model.text, service: FixtureWallMembersService())
        #expect(joined?.name == "Home Wall")
        #expect(model.text.isEmpty)
        #expect(model.notice == nil)
    }

    @Test func anOpenedLinkWaitsForTheMembersYes() {
        let model = JoinWallModel()
        model.receive(URL(string: "blocwerk-companion://join/abcdefgh12")!)
        #expect(model.pendingToken == "abcdefgh12")
        model.receive(URL(string: "blocwerk-companion://auth?code=zzzzzzzzzz")!)
        #expect(model.pendingToken == "abcdefgh12")
    }

    @Test func linkFailuresHaveTheirOwnSentences() async {
        #expect(WallLinkActions.message(for: APIError.status(429), kind: .visit) == "You have made 20 visitor links this hour. Try again later.")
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

    @Test func aPlainMemberNeverAsksForTheLinkState() async throws {
        let wallId = wall.uuidString.lowercased()
        let list = #"[{"id":"\#(wallId)","name":"Z","memberCount":3,"hasPhoto":false,"photoSha":null,"role":"Member","isOwner":false}]"#
        let (session, base) = StubURLProtocol.session { request in
            request.url?.path() == "/api/v1/me/walls" ? (200, Data(list.utf8)) : (403, Data())
        }
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let http = HTTPWallDataSource(client: APIClient(baseURL: base, session: session), store: ShaFileStore(folder: folder))
        let facts = await http.facts(wall)
        #expect(facts.links == nil)
        #expect(StubURLProtocol.recorded(for: base).allSatisfy { $0.url?.path() != "/api/v1/walls/\(wallId)/hold-links" })
    }
}

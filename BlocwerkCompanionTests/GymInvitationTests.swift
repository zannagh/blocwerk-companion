import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// Invitations to help run a gym: made and taken back by its admins, and answered by whoever has the link.
@MainActor
struct GymInvitationTests {
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!
    private nonisolated static let first = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000d101")!
    private nonisolated static let token = "sample_token-with-enough-characters-0123456"
    private nonisolated static let list =
        #"[{"id":"\#(first)","role":"Moderator","createdAt":"2026-12-29T09:00:00.1234567+00:00","expiresAt":"2027-01-05T09:00:00+00:00"}]"#
    private nonisolated static let made =
        #"{"token":"\#(token)","url":"https://blocwerk.app/gyms/invitation#\#(token)","expiresAt":"2027-01-06T09:00:00+00:00"}"#

    private func service(_ answer: @escaping @Sendable (URLRequest) -> (Int, String)) -> (APIGymService, URL) {
        let (session, base) = StubURLProtocol.session { request in
            let (status, text) = answer(request)
            return (status, Data(text.utf8))
        }
        return (APIGymService(client: APIClient(baseURL: base, session: session)), base)
    }

    /// The lists in turn, the last one stays; every change is answered with `change`.
    private func inviting(_ lists: [(Int, String)], change: (Int, String)) async -> (GymInvitationsModel, URL) {
        let left = Mutex(lists)
        let (service, base) = service { request in
            request.httpMethod == "GET" ? left.withLock { $0.count > 1 ? $0.removeFirst() : $0[0] } : change
        }
        let model = GymInvitationsModel(gymId: Self.gym, service: service)
        await model.load()
        return (model, base)
    }

    private func body(_ request: URLRequest?) throws -> [String: String] {
        try JSONDecoder().decode([String: String].self, from: request?.httpBody ?? Data())
    }

    @Test func aLinkIsMadeForTheRoleAndTheListIsReadAgain() async throws {
        let (model, base) = await inviting([(200, "[]"), (200, Self.list)], change: (200, Self.made))
        #expect(model.isOffered && model.open.isEmpty)
        model.role = .admin
        await model.invite()
        let post = StubURLProtocol.recorded(for: base).first { $0.httpMethod == "POST" }
        #expect(post?.url?.path() == "/api/v1/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001/invitations")
        #expect(try body(post) == ["role": "Admin"])
        #expect(model.link?.url.absoluteString == "https://blocwerk.app/gyms/invitation#\(Self.token)")
        #expect(model.open.map(\.id) == [Self.first] && model.error == nil)
    }

    @Test func aTakenBackInvitationHidesTheLink() async throws {
        let (model, base) = await inviting([(200, Self.list), (200, Self.list), (200, "[]")], change: (200, Self.made))
        await model.invite()
        #expect(model.link != nil)
        await model.takeBack(try #require(model.open.first))
        let delete = StubURLProtocol.recorded(for: base).first { $0.httpMethod == "DELETE" }
        #expect(delete?.url?.path().hasSuffix("/invitations/6b1b0c2e-1111-4a6f-9c11-00000000d101") == true)
        #expect(model.said == "Invitation taken back." && model.link == nil && model.open.isEmpty)
    }

    @Test func aLostAnswerShowsWhatStandsAndNoLink() async {
        let (model, _) = await inviting([(200, "[]"), (200, Self.list)], change: (502, ""))
        await model.invite()
        #expect(model.error == GymInvitationsModel.readAgain && model.said == nil && model.link == nil)
        #expect(model.open.count == 1)
    }

    @Test func aLinkFromBeforeDoesNotPassForTheLostOne() async {
        let posts = Mutex(0)
        let (service, _) = service { request in
            guard request.httpMethod == "POST" else {
                return (200, Self.list)
            }
            return posts.withLock { $0 += 1; return $0 } == 1 ? (200, Self.made) : (502, "")
        }
        let model = GymInvitationsModel(gymId: Self.gym, service: service)
        await model.load()
        model.role = .admin
        await model.invite()
        #expect(model.link != nil && model.linkRole == .admin)
        model.role = .moderator
        await model.invite()
        #expect(model.link == nil && model.error == GymInvitationsModel.readAgain)
    }

    @Test func aLostAnswerThatCannotBeReadAfterSaysSo() async throws {
        let (model, _) = await inviting([(200, Self.list), (502, "")], change: (502, ""))
        await model.takeBack(try #require(model.open.first))
        #expect(model.error == GymSettingsModel.unknown && model.said == nil && model.open.count == 1)
    }

    @Test(arguments: [
        (400, "There are 10 open invitations already. Take one back first.",
         "There are 10 open invitations already. Take one back first."),
        (403, "Only the gym's admins can do this.", GymSettingsModel.adminsOnly),
    ])
    func aRefusalUsesTheInstancesWords(status: Int, message: String, shown: String) async {
        let (model, _) = await inviting([(200, "[]")], change: (status, #"{"message":"\#(message)"}"#))
        await model.invite()
        #expect(model.error == shown && model.link == nil)
    }

    @Test func anInstanceWithoutInvitationsOffersNone() async {
        let (model, _) = await inviting([(404, "")], change: (404, ""))
        #expect(model.isUnsupported && !model.isOffered && model.readError == nil)
    }

    private nonisolated static func offer(held: Bool = false) -> String {
        #"{"gymId":"\#(gym)","gymName":"Boulder Gym","gymAddress":"Munich","role":"Moderator","expiresAt":"2027-01-05T09:00:00+00:00","alreadyHeld":\#(held)}"#
    }

    private nonisolated static func details(role: String) -> String {
        #"{"id":"\#(gym)","name":"Boulder Gym","kind":"Gym","address":"Munich","isHidden":false,"myRole":\#(role)}"#
    }

    private func opened(
        _ open: (Int, String), accept: (Int, String) = (200, ""), role: String = "null"
    ) async -> (GymJoinModel, URL) {
        let (service, base) = service { request in
            let path = request.url!.path()
            return path.hasSuffix("/open") ? open : path.hasSuffix("/accept") ? accept : (200, Self.details(role: role))
        }
        let model = GymJoinModel(token: Self.token, service: service)
        await model.load()
        return (model, base)
    }

    @Test func theTokenIsSentInTheBodyAndInNoAddress() async throws {
        let (model, base) = await opened((200, Self.offer()), accept: (200, #"{"gymId":"\#(Self.gym)"}"#))
        await model.accept()
        #expect(model.joined == Self.gym && model.error == nil)
        let asked = StubURLProtocol.recorded(for: base)
        #expect(asked.compactMap { $0.url?.path() } == ["/api/v1/gyms/invitations/open", "/api/v1/gyms/invitations/accept"])
        for request in asked {
            #expect(try body(request) == ["token": Self.token])
            #expect(request.url?.absoluteString.contains(Self.token) == false)
        }
    }

    @Test func aLinkThatDoesNotWorkSaysSoInTheInstancesWords() async {
        let gone = "This invitation doesn't work any more. Ask for a new one."
        let (model, _) = await opened((404, #"{"message":"\#(gone)"}"#))
        #expect(model.step == .refused(gone))
        let (older, _) = await opened((404, ""))
        #expect(older.step == .unsupported)
        let (held, _) = await opened((200, Self.offer(held: true)))
        #expect(held.step == .held(gymId: Self.gym, gymName: "Boulder Gym"))
    }

    @Test func aLostAnswerReadsWhetherTheRoleIsHeld() async {
        let (arrived, _) = await opened((200, Self.offer()), accept: (502, ""), role: #""Moderator""#)
        await arrived.accept()
        #expect(arrived.step == .held(gymId: Self.gym, gymName: "Boulder Gym") && arrived.joined == nil)
        let (lost, _) = await opened((200, Self.offer()), accept: (502, ""))
        await lost.accept()
        #expect(lost.error == GymJoinModel.notYet && lost.joined == nil)
        let (refused, _) = await opened((200, Self.offer()), accept: (400, #"{"message":"No."}"#))
        await refused.accept()
        #expect(refused.error == "No." && refused.joined == nil)
    }

    @Test func theLinkOpensItsPageOnlyWithATokenAndWhenSignedIn() throws {
        let origin = try #require(URL(string: "https://blocwerk.app"))
        let url = try #require(URL(string: "https://blocwerk.app/gyms/invitation#\(Self.token)"))
        #expect(AppLink.parse(url) == .pages([.gymInvitation(token: Self.token)], origin: origin))
        #expect(!WallRoute.gymInvitation(token: Self.token).webPath.contains(Self.token))
        let signedOut = AppLinkModel()
        #expect(signedOut.receive(url, active: origin, known: [], signedIn: false))
        #expect(signedOut.pages == nil && signedOut.gymVisit == nil && signedOut.webPage?.url == url)
    }
}

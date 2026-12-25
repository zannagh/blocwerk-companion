import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct AccessRequestTests {
    private let wall = UUID()

    private func client(_ handler: @escaping StubURLProtocol.Handler) -> (APIClient, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_abc"), session: session), base)
    }

    @Test func everyPhaseIsTheServersWord() async throws {
        for (word, phase) in [
            ("canRequest", AccessPhase.canRequest), ("pending", .pending), ("notAccepted", .notAccepted),
            ("alreadyMember", .alreadyMember), ("notTakingRequests", .notTakingRequests), ("later", .unknown("later"))
        ] {
            let (client, base) = client { _ in (200, Data("{\"phase\":\"\(word)\"}".utf8)) }
            let model = AccessRequestModel(wallId: wall, client: client)
            await model.refresh()
            #expect(model.load == .loaded(phase))
            let request = try #require(StubURLProtocol.recorded(for: base).first)
            #expect(request.httpMethod == "GET")
            #expect(request.url?.path() == "/api/v1/walls/\(WallPaths.id(wall))/access-requests")
        }
    }

    @Test func theRequestBodyIsTheServersShape() async throws {
        let (client, base) = client { _ in (200, Data("{\"phase\":\"pending\"}".utf8)) }
        let model = AccessRequestModel(wallId: wall, client: client)
        model.note = "  I climb here on Sundays.  "
        model.shownName = "Sam"
        #expect(await model.send())
        #expect(model.load == .loaded(.pending))
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.httpMethod == "POST")
        let sent = try #require(try JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: String])
        #expect(sent == ["note": "I climb here on Sundays.", "shownName": "Sam"])
        let empty = try JSONSerialization.jsonObject(with: JSONEncoder().encode(AccessRequestBody(note: " ", shownName: "")))
        #expect((empty as? [String: Any])?.isEmpty == true)
    }

    @Test func capsAndRefusalsAreTheServersSentences() async {
        for status in [400, 429] {
            let sentence = "You can ask for five walls a day."
            let (client, _) = client { _ in (status, Data("{\"message\":\"\(sentence)\"}".utf8)) }
            let model = AccessRequestModel(wallId: wall, client: client)
            #expect(await model.send() == false)
            #expect(model.message == sentence)
            #expect(model.load == .idle)
        }
    }

    @Test func aWallThatTakesNoRequestsOrAKioskOffersNothing() async {
        for status in [404, 403] {
            let (client, _) = client { _ in (status, Data()) }
            let model = AccessRequestModel(wallId: wall, client: client)
            await model.refresh()
            #expect(model.load == .unavailable)
        }
    }

    @Test func aSignedOutReaderSendsNothing() async {
        let (_, base) = client { _ in (200, Data()) }
        let model = AccessRequestModel(wallId: wall, client: nil)
        model.note = "hello"
        await model.refresh()
        #expect(await model.send() == false)
        #expect(!model.isSignedIn)
        #expect(model.load == .idle)
        #expect(StubURLProtocol.recorded(for: base).isEmpty)
    }

    @Test func sharingInfoIsOffUnlessTheServerSaysOn() throws {
        let json = """
        {"id":"00000000-0000-0000-0000-00000000b10c","name":"Alex","accountName":"Alex","customDisplayName":null,
        "role":"User","memberSince":"2025-01-01T00:00:00+00:00","avatarUrl":null,"homeWallId":null,"gradeScale":"v",
        "notifications":{}\(" ,\"sharesInfoOnPublicWalls\":false")}
        """
        let off = try DocumentDecoder.decode(MeProfile.self, from: Data(json.utf8))
        #expect(off.sharesInfoOnPublicWalls == false)
        let on = off.applying(ProfilePatch(sharesInfoOnPublicWalls: true))
        #expect(on.sharesInfoOnPublicWalls == true)
        let silent = try DocumentDecoder.decode(MeProfile.self, from: Data(json.replacing(",\"sharesInfoOnPublicWalls\":false", with: "").utf8))
        #expect(silent.sharesInfoOnPublicWalls == nil)
        let body = try JSONEncoder().encode(ProfilePatch(sharesInfoOnPublicWalls: true))
        #expect(try JSONSerialization.jsonObject(with: body) as? [String: Bool] == ["sharesInfoOnPublicWalls": true])
    }

    @Test func theSettingSaysWhatTheServerDoes() {
        let text = PublicSharingCard.explanation
        #expect(text.hasPrefix("Off: visitors of a public wall who are not members see what you set and climbed"))
        for claim in [
            "comments you write after you have closed our notice, on the website or in this app, that a wall of yours is public",
            "a made-up name that changes with every visit",
            "Your picture and your videos are not shown.",
            "your scores on it stay visible under the made-up name",
            "On: they see your name", "your comments (also old ones, and those you wrote before the wall was public)",
            "Members of your walls see you as before either way.",
            "Before you switch it on: visitors then know which comments and climbs are yours.",
            "you do not get a made-up name back"
        ] {
            #expect(text.contains(claim), "\(claim)")
        }
        #expect(!text.contains("blurred") && !text.contains("not the text of your comments"))
    }
}

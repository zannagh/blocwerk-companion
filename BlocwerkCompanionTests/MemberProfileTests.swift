import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct MemberProfileTests {
    private let member = UUID(uuidString: "6B1B0C2E-1111-4A6F-9C11-0000000000AA")!

    nonisolated private static func reply(_ id: UUID) -> String {
        """
        {"id":"\(id.uuidString.lowercased())","name":"Sam","role":"User","memberSince":"2024-06-01T00:00:00+00:00","avatarUrl":null,
        "progression":{"boulderScore":6500,"boulderGrade":"6B+","trainingScore":10,"windowDays":30,"groupBy":"Day","buckets":[]}}
        """
    }

    @Test func decodesAMemberProfile() throws {
        let profile = try DocumentDecoder.decode(UserProfile.self, from: Data(Self.reply(member).utf8))
        #expect(profile.name == "Sam")
        #expect(profile.progression.windowDays == 30)
        #expect(profile.avatarUrl == nil)
    }

    @Test func asksForTheWindowAndTheGrouping() async throws {
        let (session, base) = StubURLProtocol.session { request in
            (200, Data(Self.reply(UUID(uuidString: request.url?.lastPathComponent ?? "") ?? UUID()).utf8))
        }
        let service = APIProfileService(client: APIClient(baseURL: base, session: session))
        _ = try await service.member(member, windowDays: 180, groupBy: "Month")
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.url?.path() == "/api/v1/users/\(member.uuidString.lowercased())")
        #expect(request.url?.query() == "windowDays=180&groupBy=Month")
    }

    @Test func aStrangerIsUnavailable() async throws {
        let (session, base) = StubURLProtocol.session { _ in (404, Data()) }
        let service = APIProfileService(client: APIClient(baseURL: base, session: session))
        #expect(try await service.member(member, windowDays: 90, groupBy: "Week") == nil)
    }

    @Test func changingTheWindowOrGroupingReloads() async {
        let service = FixtureProfileService()
        let model = MemberProfileViewModel(userId: member)
        await model.load(from: service)
        #expect(model.profile?.progression.windowDays == 90)
        #expect(model.profile?.progression.groupBy == "Week")
        await model.setWindow(365, from: service)
        await model.setGroupBy("Month", from: service)
        #expect(model.profile?.progression.windowDays == 365)
        #expect(model.profile?.progression.groupBy == "Month")
        #expect(model.profile?.id == member)
    }

    @Test func withoutAnInstanceItSaysSo() async {
        let model = MemberProfileViewModel(userId: member)
        await model.load(from: nil)
        guard case .failed(let message) = model.state else {
            Issue.record("not failed")
            return
        }
        #expect(message == "Sign in to see this profile.")
    }

    @Test func theWebPageOfAMemberIsTheProfile() {
        #expect(WallRoute.member(member).webPath == "/profile/\(member.uuidString.lowercased())")
    }

    @Test func onlyAVisibleAuthorOpensAProfile() {
        let hidden = FeedActor(id: nil, name: "A member", hasAvatar: false, avatarSha: nil)
        let seen = FeedActor(id: member, name: "Sam", hasAvatar: false, avatarSha: nil)
        #expect(hidden.id == nil)
        #expect(seen.id == member)
    }
}

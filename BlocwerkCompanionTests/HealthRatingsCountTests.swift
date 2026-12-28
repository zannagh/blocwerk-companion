import Foundation
import Testing
@testable import Blocwerk

/// Taking back the ratings from Health without switching Health off.
struct HealthRatingsCountTests {
    @Test func theRouteTakesTheRatingsBackAndReadsSinceWhen() async throws {
        let (session, base) = StubURLProtocol.session { _ in
            (200, Data(#"{"enabled":true,"since":"2026-12-01T10:00:00Z","ratingsCountSince":null}"#.utf8))
        }
        let service = APIHealthService(client: APIClient(baseURL: base, session: session), accountId: UUID())

        let answer = try await service.setRatingsCount(false)

        #expect(answer.enabled && answer.ratingsCountSince == nil)
        let sent = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(sent.httpMethod == "PUT" && sent.url?.path == "/api/v1/me/health/ratings-count")
    }

    @Test func aReadSaysSinceWhenTheyCount() throws {
        let json = #"{"enabled":true,"since":"2026-12-01T10:00:00Z","ratingsCountSince":"2026-12-23T08:00:00Z"}"#
        let read = try DocumentDecoder.decode(HealthOptIn.self, from: Data(json.utf8))
        #expect(read.ratingsCountSince != nil && read.enabled)
    }

    @Test func theFakeInstanceKeepsHealthOnWhenTheRatingsStop() async throws {
        let service = FakeHealthService()
        service.enabled = true
        service.ratingsCountSince = HealthTestData.now
        let answer = try await service.setRatingsCount(false)
        #expect(answer.enabled && answer.ratingsCountSince == nil)
    }
}

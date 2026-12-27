import Foundation
import Testing
@testable import Blocwerk

/// The effort field and route: decoding with and without it, the request, and the scale's words.
struct ActivityEffortTests {
    private func detail(_ extra: String) throws -> ActivityDetail {
        let json = """
        {"id":"6b1b0c2e-1111-4a6f-9c11-000000000001","startedAt":"2026-11-28T17:05:30+00:00","durationMinutes":70,
        "durationIsManual":false,"boulders":[],"hangboard":[],"pullups":[],"wallName":null\(extra)}
        """
        return try DocumentDecoder.decode(ActivityDetail.self, from: Data(json.utf8))
    }

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (APIActivityService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_abc"), session: session)
        return (APIActivityService(client: client), base)
    }

    @Test func tellsAMissingFieldFromNoRating() throws {
        #expect(try detail("").effort == .unsupported)
        #expect(try detail(#","effort":null"#).effort == .unrated)
        #expect(try detail(#","effort":7,"effortSource":"User""#).effort == .rated(7))
    }

    @Test(arguments: [0, 11, -3]) func aRatingOffTheScaleReadsAsUnrated(value: Int) throws {
        #expect(try detail(#","effort":\#(value)"#).effort == .unrated)
    }

    @Test func decodesTheListWithAndWithoutRatings() throws {
        let row = #""date":"2026-11-28","startedAt":"2026-11-28T17:05:30+00:00","durationMinutes":95,"#
            + #""boulderCount":1,"hangboardCount":0,"pullupCount":0,"wallName":null"#
        let json = """
        [{"id":"6b1b0c2e-1111-4a6f-9c11-000000000001",\(row),"effort":3},
        {"id":"6b1b0c2e-1111-4a6f-9c11-000000000002",\(row)}]
        """
        let activities = try DocumentDecoder.decode([ActivitySummary].self, from: Data(json.utf8))
        #expect(activities.map(\.effort) == [.rated(3), .unsupported])
    }

    @Test func decodesTheSessionRatingOfARow() throws {
        let row = #""date":"2026-11-28","startedAt":"2026-11-28T17:05:30+00:00","durationMinutes":95,"#
            + #""boulderCount":1,"hangboardCount":0,"pullupCount":0,"wallName":null"#
        let json = """
        [{"id":"6b1b0c2e-1111-4a6f-9c11-000000000001",\(row),"sessionRating":4},
        {"id":"6b1b0c2e-1111-4a6f-9c11-000000000002",\(row),"sessionRating":null},
        {"id":"6b1b0c2e-1111-4a6f-9c11-000000000003",\(row)}]
        """
        let activities = try DocumentDecoder.decode([ActivitySummary].self, from: Data(json.utf8))
        #expect(activities.map(\.sessionRating) == [.rated(4), .unrated, .unsupported])
    }

    @Test(arguments: [ActivityEffort.unsupported, .unrated, .rated(10)])
    func survivesARoundTrip(effort: ActivityEffort) throws {
        let summary = ActivitySummary(
            id: UUID(), date: CalendarDay(year: 2026, month: 11, day: 28), startedAt: Date(timeIntervalSince1970: 0),
            durationMinutes: 1, boulderCount: 0, hangboardCount: 0, pullupCount: 0, wallName: nil, effort: effort)
        let copy = try JSONDecoder().decode(ActivitySummary.self, from: JSONEncoder().encode(summary))
        #expect(copy.effort == effort)
    }

    @Test func putsTheRatingAndAnExplicitNullToClear() async throws {
        let id = UUID()
        let (service, base) = service { _ in (204, Data()) }
        try await service.setEffort(id, rating: 8)
        try await service.setEffort(id, rating: nil)
        let requests = StubURLProtocol.recorded(for: base)
        #expect(requests.map(\.httpMethod) == ["PUT", "PUT"])
        #expect(requests.first?.url?.path() == "/api/v1/me/activities/\(id.uuidString.lowercased())/effort")
        let bodies = requests.compactMap { $0.httpBody.map { String(decoding: $0, as: UTF8.self) } }
        #expect(bodies == [#"{"effort":8}"#, #"{"effort":null}"#])
    }

    @Test func anInstanceWithoutTheRouteThrows404() async {
        let (service, _) = service { _ in (404, Data()) }
        await #expect(throws: APIError.status(404)) {
            try await service.setEffort(UUID(), rating: 5)
        }
    }

    @Test func namesTheScaleAsAppleDoes() {
        let words = EffortScale.range.map(EffortScale.word(for:))
        #expect(words == ["Easy", "Easy", "Easy", "Moderate", "Moderate", "Moderate", "Hard", "Hard", "All Out", "All Out"])
        #expect(EffortScale.title(7) == "7 · Hard")
        #expect(EffortScale.spoken(10) == "Effort 10 of 10, All Out")
    }
}

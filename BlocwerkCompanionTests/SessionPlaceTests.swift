import Foundation
import Testing
@testable import Blocwerk

/// A live session that is not on a wall, and the day "Logged today" asks for.
@MainActor
struct SessionPlaceTests {
    private nonisolated static let gym = "6b1b0c2e-1111-4a6f-9c11-00000000b001"
    private nonisolated static let id = "6b1b0c2e-1111-4a6f-9c11-00000000a002"

    private nonisolated static func json(wall: String = "null", gym: String = "null", gymName: String = "null") -> Data {
        Data(#"{"id":"\#(id)","wallId":\#(wall),"startedAt":"2026-12-03T17:30:00+00:00","endedAt":null,"wallName":null,"project":null,"closesAt":null,"gymId":\#(gym),"gymName":\#(gymName),"place":"none"}"#.utf8)
    }

    private func service(_ answers: @escaping @Sendable (String) -> (Int, Data)) -> (APIActivityService, URL) {
        let (session, base) = StubURLProtocol.session { answers($0.url?.path() ?? "") }
        return (APIActivityService(client: APIClient(baseURL: base, session: session)), base)
    }

    @Test func aSessionByGradeIsSeen() async throws {
        let (service, base) = service { $0 == "/api/v1/sessions/active" ? (200, Self.json()) : (404, Data()) }
        let live = try #require(try await service.activeSession())
        #expect(live.wallId == nil && live.gymId == nil && live.placeName == "By grade")
        #expect(StubURLProtocol.recorded(for: base).count == 1)
        #expect(ActivitySessionNotice.title(of: live) == "Session by grade in progress")
        #expect(ActivityPaths.finishSession(live) == "/api/v1/me/sessions/\(Self.id)/finish")
    }

    @Test func aGymsSessionIsKeptAndEndedOnTheGymsRoutes() async throws {
        let (service, _) = service { path in
            path == "/api/v1/sessions/active"
                ? (200, Self.json(gym: "\"\(Self.gym)\"", gymName: "\"Boulder Gym\"")) : (404, Data())
        }
        let live = try #require(try await service.activeSession())
        #expect(ActivitySessionNotice.title(of: live) == "Session in progress at Boulder Gym")
        #expect(ActivityPaths.finishSession(live) == "/api/v1/gyms/\(Self.gym)/sessions/\(Self.id)/finish")
        #expect(ActivityPaths.keepSession(live) == "/api/v1/gyms/\(Self.gym)/sessions/\(Self.id)/keep")
    }

    @Test func anOlderInstanceIsAskedForItsWallSession() async throws {
        let wall = UUID()
        let (service, _) = service { path in
            path == "/api/v1/me/sessions/active" ? (200, Self.json(wall: "\"\(wall.uuidString)\"")) : (404, Data())
        }
        #expect(try await service.activeSession()?.wallId == wall)
        let (empty, _) = self.service { _ in (404, Data()) }
        #expect(try await empty.activeSession() == nil)
        // A failing instance is not one without a session.
        let (failing, _) = self.service { _ in (500, Data()) }
        await #expect(throws: (any Error).self) { try await failing.activeSession() }
    }

    @Test func aGradeIsNotShownTwice() {
        func shown(_ name: String, _ grade: String?) -> String? {
            BoulderAttemptSummary(boulderName: name, grade: grade, bestResult: "Send", attemptCount: 1).shownGrade
        }
        #expect(shown("6B", "6B") == nil && shown("Arete", "6B") == "6B" && shown("Arete", "") == nil)
    }

    @Test func todayIsTheDayInTheInstancesZone() throws {
        // 23:30 UTC on 3 December: already the 4th in Berlin.
        let late = try #require(CalendarDay("2026-12-03")).date.addingTimeInterval(11.5 * 3_600)
        #expect(CalendarDay.today(now: late).text == "2026-12-03")
        #expect(CalendarDay.today(now: late, in: ProfileTimeZone.known("Europe/Berlin").zone).text == "2026-12-04")
        #expect(ProfileTimeZone.unreported.zone == .gmt && ProfileTimeZone.unsupported.zone == .gmt)
    }

    private func profile(_ zone: String) throws -> MeProfile {
        let json = #"{"id":"\#(Self.id)","name":"A","accountName":"A","customDisplayName":null,"role":"User","memberSince":"2025-01-01T00:00:00+00:00","avatarUrl":null,"homeWallId":null,"gradeScale":"font","notifications":{}\#(zone)}"#
        return try DocumentDecoder.decode(MeProfile.self, from: Data(json.utf8))
    }

    @Test func thePhonesZoneIsReportedOnceWhereTheInstanceKeepsOne() async throws {
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        let bar = TabBarState()
        var sent: [String?] = []
        await bar.takeZone(of: try profile(""), phone: berlin) { sent.append($0.timeZone); throw APIError.status(400) }
        #expect(sent.isEmpty && bar.dayZone == .gmt)
        await bar.takeZone(of: try profile(#","timeZone":"Europe/Berlin""#), phone: berlin) { sent.append($0.timeZone); throw APIError.status(400) }
        #expect(sent.isEmpty && bar.dayZone == berlin)
        // Refused: the instance still counts in UTC, and it is not asked again.
        for _ in 0..<2 {
            await bar.takeZone(of: try profile(#","timeZone":null"#), phone: berlin) { sent.append($0.timeZone); throw APIError.status(400) }
        }
        #expect(sent == ["Europe/Berlin"] && bar.dayZone == .gmt)
        bar.reset()
        let saved = try profile(#","timeZone":"Europe/Berlin""#)
        await bar.takeZone(of: try profile(#","timeZone":null"#), phone: berlin) { _ in saved }
        #expect(bar.dayZone == berlin)
    }
}

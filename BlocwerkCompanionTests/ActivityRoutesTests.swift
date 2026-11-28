import Foundation
import Testing
import UIKit
@testable import Blocwerk

@MainActor
struct ActivityRoutesTests {
    private let now = Date(timeIntervalSince1970: 1_795_000_000)

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (APIActivityService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (APIActivityService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_k"), session: session)), base)
    }

    private func body(of request: URLRequest) throws -> [String: Any] {
        let data = try #require(request.httpBody)
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @Test func theDayRouteAnswersAnyDay() async throws {
        let json = """
        {"date":"2025-01-15","boulders":[{"boulderName":"Slab","grade":"6B","bestResult":"Send","attemptCount":2}],"hangboard":[],"pullups":[],"sessionDurationMinutes":75}
        """
        let (service, base) = service { _ in (200, Data(json.utf8)) }
        let day = CalendarDay(year: 2025, month: 1, day: 15)
        let response = try #require(try await service.day(day))
        #expect(response.boulders.count == 1)
        let summary = DaySummary(response: response)
        #expect(summary.durationMinutes == 75)
        #expect(!summary.isEmpty)
        #expect(StubURLProtocol.recorded(for: base).first?.url?.path() == "/api/v1/me/days/2025-01-15")
    }

    @Test func aZeroLengthDayHasNoDuration() {
        let response = DayResponse(date: CalendarDay(year: 2025, month: 1, day: 15), boulders: [], hangboard: [], pullups: [], sessionDurationMinutes: 0)
        #expect(DaySummary(response: response).durationMinutes == nil)
        #expect(DaySummary(response: response).isEmpty)
    }

    @Test func aMissingDayRouteIsNilNotAnError() async throws {
        let (service, _) = service { _ in (404, Data()) }
        #expect(try await service.day(CalendarDay(year: 2025, month: 1, day: 15)) == nil)
    }

    @Test func savesTheWindowAndTheGroupingAsAMergePatch() async throws {
        let progression = #"{"boulderScore":1,"boulderGrade":null,"trainingScore":2,"windowDays":180,"groupBy":"Month","buckets":[]}"#
        let (service, base) = service { _ in (200, Data(progression.utf8)) }
        let saved = try await service.setProgression(windowDays: 180, groupBy: nil)
        #expect(saved.windowDays == 180)
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.httpMethod == "PATCH")
        #expect(request.url?.path() == "/api/v1/me/progression")
        let sent = try body(of: request)
        #expect(sent["windowDays"] as? Int == 180)
        #expect(sent["groupBy"] == nil)
    }

    @Test func savesAnActivitysLength() async throws {
        let id = UUID()
        let detail = """
        {"id":"\(id.uuidString.lowercased())","startedAt":"2026-11-28T10:00:00+00:00","durationMinutes":95,"durationIsManual":true,
        "boulders":[],"hangboard":[],"pullups":[],"wallName":null,"gymName":"Boulderwelt"}
        """
        let (service, base) = service { _ in (200, Data(detail.utf8)) }
        let saved = try await service.setDuration(id, minutes: 95)
        #expect(saved.durationIsManual)
        #expect(saved.gymName == "Boulderwelt")
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.httpMethod == "PATCH")
        #expect(request.url?.path() == "/api/v1/me/activities/\(id.uuidString.lowercased())")
        #expect(try body(of: request)["durationMinutes"] as? Int == 95)
    }

    @Test func theLengthIsClampedToADay() async {
        let model = ActivityDetailViewModel()
        let service = FixtureActivityService(now: now)
        let id = ActivityFixtures.activities(now: now)[0].id
        await model.saveDuration(id, minutes: 99_999, to: service)
        guard case .loaded(let detail?) = model.state else {
            Issue.record("not loaded")
            return
        }
        #expect(detail.durationMinutes == 1_440)
        #expect(model.saved)
        await model.saveDuration(id, minutes: -5, to: service)
        if case .loaded(let again?) = model.state {
            #expect(again.durationMinutes == 0)
        }
    }

    @Test func aRefusedLengthSaysSo() async {
        let (service, _) = service { _ in (400, Data()) }
        let model = ActivityDetailViewModel()
        await model.saveDuration(UUID(), minutes: 10, to: service)
        #expect(model.saved == false)
        #expect(model.saveError == "Could not save the length. Check your connection and try again.")
    }

    @Test func aStartedSessionSendsItsReplayKeyAndKeepsItOnRetry() async throws {
        let wall = UUID()
        let key = UUID()
        let reply = """
        {"id":"6b1b0c2e-1111-4a6f-9c11-000000000002","wallId":"\(wall.uuidString.lowercased())","startedAt":"2026-11-28T10:00:00+00:00","endedAt":null,"wallName":"Home"}
        """
        let (service, base) = service { _ in (200, Data(reply.utf8)) }
        let session = try await service.startSession(wallId: wall, clientRequestId: key)
        #expect(session.wallName == "Home")
        _ = try await service.startSession(wallId: wall, clientRequestId: key)
        let sent = StubURLProtocol.recorded(for: base).compactMap { try? body(of: $0)["clientRequestId"] as? String }
        #expect(sent == [key.uuidString, key.uuidString])
    }

    @Test func theSessionKeyChangesOnlyAfterAStart() async {
        let model = ActivityViewModel(service: FixtureActivityService(now: now), today: CalendarDay.today(now: now))
        await model.load()
        let first = model.startRequestId
        await model.startSession(on: MeWall(id: UUID(), name: "Home", memberCount: 1, hasPhoto: false, photoSha: nil))
        #expect(model.startRequestId != first)
    }

    @Test func aGymActivityNamesTheGym() {
        let summary = ActivitySummary(
            id: UUID(), date: CalendarDay(year: 2026, month: 11, day: 28), startedAt: .now, durationMinutes: 60,
            boulderCount: 3, hangboardCount: 0, pullupCount: 0, wallName: nil, gymName: "Boulderwelt")
        #expect(ActivityFormat.meta(of: summary) == "3 boulders · TopLogger · Boulderwelt")
    }

    @Test func changingTheWindowReloadsTheProgression() async throws {
        let model = ActivityViewModel(service: FixtureActivityService(now: now), today: CalendarDay.today(now: now))
        await model.load()
        await model.setProgression(windowDays: 14)
        #expect(model.notice == nil)
        #expect(model.content != nil)
    }

    @Test func anInstanceWithoutTheRouteSaysSoWhenTheWindowChanges() async {
        let model = ActivityViewModel(service: LegacyActivityService(now: now), today: CalendarDay.today(now: now))
        await model.load()
        await model.setProgression(windowDays: 14)
        #expect(model.notice == "Could not change the progression. Check your connection and try again.")
    }

    @Test func theAvatarGoesUpAsTheRawImage() async throws {
        let profile = """
        {"id":"00000000-0000-0000-0000-00000000b10c","name":"Alex","accountName":"Alex","customDisplayName":null,"role":"User",
        "memberSince":"2025-01-01T00:00:00+00:00","avatarUrl":"/api/users/00000000-0000-0000-0000-00000000b10c/avatar","homeWallId":null,"gradeScale":"font","notifications":{}}
        """
        let (session, base) = StubURLProtocol.session { _ in (200, Data(profile.utf8)) }
        let service = APIProfileService(client: APIClient(baseURL: base, session: session))
        let bytes = Data([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3])
        let updated = try await service.setAvatar(bytes, contentType: "image/jpeg")
        #expect(updated.avatarUrl != nil)
        _ = try await service.removeAvatar()
        let requests = StubURLProtocol.recorded(for: base)
        #expect(requests[0].httpMethod == "PUT")
        #expect(requests[0].url?.path() == "/api/v1/me/avatar")
        #expect(requests[0].value(forHTTPHeaderField: "Content-Type") == "image/jpeg")
        #expect(requests[0].httpBody == bytes)
        #expect(requests[1].httpMethod == "DELETE")
    }

    @Test func aNewPictureReloadsTheAvatar() async {
        let model = ProfileViewModel(service: FixtureProfileService())
        await model.load()
        #expect(model.avatarRevision == 0)
        await model.setAvatar(Data([1, 2, 3]))
        #expect(model.avatarRevision == 1)
        #expect(model.profile?.avatarUrl != nil)
        await model.setAvatar(nil)
        #expect(model.avatarRevision == 2)
        #expect(model.profile?.avatarUrl == nil)
    }

    @Test func aPickedPhotoIsScaledDownToJpeg() throws {
        let size = CGSize(width: 3_000, height: 2_000)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
        let png = try #require(image.pngData())
        let prepared = try #require(AvatarImage.prepare(png))
        let result = try #require(UIImage(data: prepared))
        #expect(max(result.size.width, result.size.height) * result.scale <= 1_024)
        #expect(prepared.prefix(2) == Data([0xFF, 0xD8]))
        #expect(AvatarImage.prepare(Data([1, 2, 3])) == nil)
    }
}

/// An instance from before the newer routes: every default of `ActivityService` applies.
private struct LegacyActivityService: ActivityService {
    var now: Date
    private var base: FixtureActivityService { FixtureActivityService(now: now) }
    var cacheIdentity: String { "legacy" }
    func progression() async throws -> Progression { try await base.progression() }
    func activities() async throws -> [ActivitySummary] { try await base.activities() }
    func activity(_ id: UUID) async throws -> ActivityDetail? { try await base.activity(id) }
    func grid() async throws -> [DayActivity] { try await base.grid() }
    func activeSession() async throws -> ClimbingSession? { nil }
    func startSession(wallId: UUID) async throws -> ClimbingSession { throw URLError(.badURL) }
    func endSession() async throws {}
    func walls() async throws -> [MeWall] { [] }
    func saveHangboard(_ request: SaveHangboardRequest) async throws {}
    func savePullups(_ request: SavePullupRequest) async throws {}
    func deleteHangboard(_ id: UUID) async throws {}
    func deletePullups(_ id: UUID) async throws {}
}

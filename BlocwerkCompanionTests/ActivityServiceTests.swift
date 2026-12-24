import Foundation
import Testing
@testable import Blocwerk

struct ActivityServiceTests {
    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (APIActivityService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_abc"), session: session)
        return (APIActivityService(client: client), base)
    }

    @Test func readsTheGridForTheLongestRange() async throws {
        let (service, base) = service { _ in (200, Data(#"[{"date":"2026-11-28","intensity":3}]"#.utf8)) }
        let grid = try await service.grid()
        #expect(grid.first?.intensity == 3)
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.url?.path() == "/api/v1/me/activity-grid")
        #expect(request.url?.query() == "weeks=260")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_abc")
    }

    @Test func noOpenSessionIsNil() async throws {
        let (service, _) = service { _ in (404, Data(#"{"error":"No session is currently open."}"#.utf8)) }
        #expect(try await service.activeSession() == nil)
    }

    @Test func anUnknownActivityIsNil() async throws {
        let (service, _) = service { _ in (404, Data()) }
        #expect(try await service.activity(UUID()) == nil)
    }

    @Test func startsASessionOnAWall() async throws {
        let wall = UUID()
        let reply = """
        {"id":"6b1b0c2e-1111-4a6f-9c11-000000000002","wallId":"\(wall.uuidString.lowercased())","startedAt":"2026-11-28T10:00:00+00:00","endedAt":null}
        """
        let (service, base) = service { _ in (200, Data(reply.utf8)) }
        let session = try await service.startSession(wallId: wall)
        #expect(session.wallId == wall)
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.httpMethod == "POST")
        #expect(request.url?.path() == "/api/v1/me/sessions")
        let body = try JSONDecoder().decode(StartSessionRequest.self, from: try #require(request.httpBody))
        #expect(body.wallId == wall)
    }

    @Test func savesTrainingWithTheWebTotals() async throws {
        let (service, base) = service { _ in (200, Data("{}".utf8)) }
        try await service.saveHangboard(SaveHangboardRequest(edgeSizeMm: 18, additionalWeightKg: 2.5, durationSeconds: 61.5, sets: 3))
        try await service.savePullups(SavePullupRequest(repetitions: 30, additionalWeightKg: 0, sets: 3))
        let requests = StubURLProtocol.recorded(for: base)
        #expect(requests.map { $0.url?.path() } == ["/api/v1/me/training/hangboard", "/api/v1/me/training/pullups"])
        let hangboard = try JSONSerialization.jsonObject(with: try #require(requests[0].httpBody)) as? [String: Any]
        #expect(hangboard?["edgeSizeMm"] as? Int == 18)
        #expect(hangboard?["durationSeconds"] as? Double == 61.5)
        #expect(hangboard?["sets"] as? Int == 3)
    }

    @Test func savesAndThrowsAwayASessionByItsKey() async throws {
        let id = UUID()
        let key = UUID()
        let (service, base) = service { request in
            request.httpMethod == "PUT" ? (200, Data(#"{"id":"\#(id.uuidString)","sets":2}"#.utf8)) : (204, Data())
        }
        let sent = TrainingSoFarRequest(revision: 3, sets: 2, additionalWeightKg: 0, repetitions: 9)
        #expect(try await service.saveTraining(.pullups, key: key, soFar: sent) == id)
        try await service.throwAwayTraining(.hangboard, key: key)
        let requests = StubURLProtocol.recorded(for: base)
        #expect(requests.map(\.httpMethod) == ["PUT", "DELETE"])
        #expect(requests.map { $0.url?.path() } == [
            "/api/v1/me/training/pullups/by-key/\(WallPaths.id(key))", "/api/v1/me/training/hangboard/by-key/\(WallPaths.id(key))",
        ])
        #expect(try JSONDecoder().decode(TrainingSoFarRequest.self, from: try #require(requests[0].httpBody)) == sent)
    }

    @Test func deletesATrainingSession() async throws {
        let id = UUID()
        let (service, base) = service { _ in (204, Data()) }
        try await service.deleteHangboard(id)
        try await service.deletePullups(id)
        let requests = StubURLProtocol.recorded(for: base)
        #expect(requests.map(\.httpMethod) == ["DELETE", "DELETE"])
        #expect(requests[0].url?.path() == "/api/v1/me/training/hangboard/\(id.uuidString.lowercased())")
        #expect(requests[1].url?.path() == "/api/v1/me/training/pullups/\(id.uuidString.lowercased())")
    }

    @Test func deletesAnActivityUnderMe() async throws {
        let id = UUID()
        let (service, base) = service { _ in (204, Data()) }
        try await service.deleteActivity(id)
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.httpMethod == "DELETE")
        #expect(request.url?.path() == "/api/v1/me/activities/\(id.uuidString.lowercased())")
    }

    @Test func anOlderInstanceRefusesTheActivityDeleteWithItsStatus() async {
        let (service, _) = service { _ in (405, Data()) }
        await #expect(throws: APIError.status(405)) { try await service.deleteActivity(UUID()) }
    }

    @Test func aRefusedWriteThrowsItsStatus() async {
        let (service, _) = service { _ in (400, Data()) }
        await #expect(throws: APIError.status(400)) {
            try await service.savePullups(SavePullupRequest(repetitions: 0, additionalWeightKg: 0, sets: 0))
        }
    }
}

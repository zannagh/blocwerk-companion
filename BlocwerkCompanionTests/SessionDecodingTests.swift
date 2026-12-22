import Foundation
import Testing
@testable import Blocwerk

struct SessionDecodingTests {
    private let base = #""id":"6B1B0C2E-1111-4A6F-9C11-00000000A002","wallId":"6B1B0C2E-1111-4A6F-9C11-00000000A001","startedAt":"2026-12-03T17:30:00+00:00","endedAt":null"#

    private func session(_ extra: String = "") throws -> ClimbingSession {
        try DocumentDecoder.decode(ClimbingSession.self, from: Data("{\(base)\(extra)}".utf8))
    }

    @Test func aServerWithoutTheNewFieldsHidesThem() throws {
        let old = try session()
        #expect(old.project == .unsupported)
        #expect(old.closesAt == nil)
    }

    @Test func nullAndASetProjectAreToldApart() throws {
        #expect(try session(#","project":null,"closesAt":null"#).project == .empty)
        let set = try session(
            #","project":{"boulderId":"745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e","wallId":"6B1B0C2E-1111-4A6F-9C11-00000000A001","name":"Arete","grade":"6B"},"closesAt":"2026-12-03T20:30:00+00:00""#)
        #expect(set.project.project?.name == "Arete")
        #expect(set.closesAt?.timeIntervalSince(set.startedAt) == 10_800)
    }

    @Test(arguments: [SessionProjectState.unsupported, .empty])
    func theStoredSessionReadsBackAsItWas(project: SessionProjectState) throws {
        var session = try session()
        session.project = project
        let copy = try JSONDecoder().decode(ClimbingSession.self, from: JSONEncoder().encode(session))
        #expect(copy == session)
    }

    @Test func ratingsTellMissingFromNull() throws {
        let detail = #"{"id":"6B1B0C2E-1111-4A6F-9C11-00000000A002","startedAt":"2026-12-03T17:30:00+00:00","durationMinutes":30,"durationIsManual":false,"boulders":[],"hangboard":[],"pullups":[],"wallName":null"#
        func read(_ extra: String) throws -> SessionRating {
            try DocumentDecoder.decode(ActivityDetail.self, from: Data((detail + extra + "}").utf8)).sessionRating
        }
        #expect(try read("") == .unsupported)
        #expect(try read(#","sessionRating":null"#) == .unrated)
        #expect(try read(#","sessionRating":4"#) == .rated(4))
        #expect(try read(#","sessionRating":9"#) == .unrated)
    }

    @Test func clearingSendsAnExplicitNull() throws {
        #expect(String(data: try JSONEncoder().encode(SessionProjectRequest(boulderId: nil)), encoding: .utf8) == #"{"boulderId":null}"#)
        #expect(String(data: try JSONEncoder().encode(SessionRatingRequest(rating: nil)), encoding: .utf8) == #"{"rating":null}"#)
    }

    @Test func theRoutesAreTheInstances() {
        let id = UUID()
        let text = WallPaths.id(id)
        let live = ClimbingSession(id: id, wallId: UUID(), startedAt: .now, endedAt: nil)
        #expect(ActivityPaths.finishSession(live) == "/api/v1/me/sessions/\(text)/finish")
        #expect(ActivityPaths.sessionProject(id) == "/api/v1/me/sessions/\(text)/project")
        #expect(ActivityPaths.keepSession(live) == "/api/v1/me/sessions/\(text)/keep")
        #expect(ActivityPaths.rating(id) == "/api/v1/me/activities/\(text)/rating")
    }
}

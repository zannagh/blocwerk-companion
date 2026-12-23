import Foundation
import Testing
@testable import Blocwerk

/// The new fields on the wire and on the phone: each is read with and without it.
struct CircuitWireTests {
    private func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
        try DocumentDecoder.decode(type, from: Data(json.utf8))
    }

    private func body(_ action: MarkAction) -> [String: JSONValue] {
        MarkRequest(QueuedMark(wallId: UUID(), boulderId: UUID(), action: action)).body ?? [:]
    }

    @Test func aSessionProjectWithAndWithoutLapGrades() throws {
        let start = #"{"boulderId":"745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e","#
            + #""wallId":"5c97d764-de30-4729-876a-057113711c6a","name":"Arete","grade":"5""#
        #expect(try decode(SessionProject.self, start + "}").lapGrades == nil)
        #expect(try decode(SessionProject.self, start + #","lapGrades":null}"#).lapGrades == nil)
        #expect(try decode(SessionProject.self, start + #","lapGrades":["6A"]}"#).lapGrades == ["6A"])
    }

    @Test func aBoulderWithAndWithoutLapGrades() throws {
        let start = #"{"id":"745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e","name":"Arete","grade":"5","generation":0,"#
            + #""isHistoric":false,"isArchived":false,"createdAt":"2026-11-28T01:55:08+00:00","setBy":"Pia","#
            + #""noMatch":false,"kickboardFootholdsOn":true,"handsFollowFeet":true,"#
            + #""stats":{"ascents":0,"ratingCount":0},"holds":[]"#
        #expect(try decode(BouldersDocumentBoulder.self, start + "}").lapGrades == nil)
        #expect(try decode(BouldersDocumentBoulder.self, start + #","lapGrades":["6A","6B"]}"#).lapGrades == ["6A", "6B"])
    }

    @Test func anActivityRowSaysItsLaps() throws {
        let start = #"{"id":"745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e","type":"AttemptLogged","userName":"Sam","#
            + #""details":"Send","timestamp":"2026-12-01T10:00:00+00:00""#
        let old = try decode(ActivityEntry.self, start + "}")
        #expect(old.laps == nil)
        #expect(ActivityText.boulderLine(old) == "Sam sent this")
        #expect(ActivityText.boulderLine(try decode(ActivityEntry.self, start + #","laps":3}"#)) == "Sam sent this, 3 laps")
        #expect(ActivityText.boulderLine(try decode(ActivityEntry.self, start + #","laps":1}"#)) == "Sam sent this, 1 lap")
    }

    @Test func aDaysBoulderWithAndWithoutLaps() throws {
        let start = #"{"boulderName":"Arete","grade":"6A","bestResult":"Send","attemptCount":1"#
        #expect(try decode(BoulderAttemptSummary.self, start + "}").laps == nil)
        #expect(try decode(BoulderAttemptSummary.self, start + #","laps":2}"#).laps == 2)
    }

    @Test func lapsGoWithTheLogOnlyWhenSet() {
        let with = body(.logAttempt(type: .send, requestId: UUID(), at: .now, laps: 3))
        #expect(with["laps"] == .number(3))
        let without = body(.logAttempt(type: .send, requestId: UUID(), at: .now))
        #expect(without["laps"] == nil)
        #expect(without.keys.sorted() == ["boulderId", "clientRequestId", "timestamp", "type"])
    }

    @Test func aGoQueuedBeforeCircuitsStillLoads() throws {
        let stored = """
            {"entries":[{"id":"11111111-1111-1111-1111-111111111111","wallId":"22222222-2222-2222-2222-222222222222",\
            "boulderId":"33333333-3333-3333-3333-333333333333","createdAt":802000000,\
            "action":{"logAttempt":{"type":"Send","requestId":"44444444-4444-4444-4444-444444444444","at":802000000}}}],\
            "ratings":[]}
            """
        let file = try JSONDecoder().decode(MarkQueueFile.self, from: Data(stored.utf8))
        let requestId = try #require(UUID(uuidString: "44444444-4444-4444-4444-444444444444"))
        let at = Date(timeIntervalSinceReferenceDate: 802_000_000)
        #expect(file.entries.map(\.action) == [.logAttempt(type: .send, requestId: requestId, at: at, laps: nil)])
    }

    @Test func aWaitingGoKeepsItsLaps() throws {
        let mark = QueuedMark(
            wallId: UUID(), boulderId: UUID(), action: .logAttempt(type: .flash, requestId: UUID(), at: .now, laps: 4))
        let stored = try JSONDecoder().decode(QueuedMark.self, from: JSONEncoder().encode(mark))
        #expect(stored.action == mark.action)
        let go = try #require(QueuedGo.goes(in: [stored], waiting: [stored], reader: nil).first)
        #expect(ActivityText.go(go.type.rawValue, by: "Sam", laps: go.laps) == "Sam flashed this, 4 laps")
    }
}

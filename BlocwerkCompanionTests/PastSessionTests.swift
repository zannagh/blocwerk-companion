import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// A session added afterwards: its times, what is sent, and what "Save to Health" hears.
@MainActor
struct PastSessionTests {
    private nonisolated static let session = "6b1b0c2e-1111-4a6f-9c11-00000000d001"
    private nonisolated static let activity = "6b1b0c2e-1111-4a6f-9c11-00000000d002"
    private let now = Date(timeIntervalSince1970: 1_798_010_130) // 08:15:30 in Berlin on 23 December 2026

    private nonisolated static let answer = Data(#"""
        {"session":{"id":"\#(session)","wallId":null,"startedAt":"2026-12-22T17:00:00+00:00","endedAt":"2026-12-22T19:00:00+00:00","wallName":null,"project":null,"closesAt":null,"gymId":null,"gymName":null,"place":"none"},
        "activity":{"id":"\#(activity)","startedAt":"2026-12-22T17:00:00+00:00","durationMinutes":120,"durationIsManual":false,"boulders":[],"hangboard":[],"pullups":[],"wallName":null}}
        """#.utf8)
    private nonisolated static let climb = Data(#"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000c001","grade":"6B","type":"Send"}"#.utf8)

    private func model(_ answers: @escaping @Sendable (String) -> (Int, Data)) -> (PastSessionModel, URL) {
        let (session, base) = StubURLProtocol.session { answers($0.url?.path() ?? "") }
        let time = now
        let service = APIActivityService(client: APIClient(baseURL: base, session: session))
        return (PastSessionModel(service: service, timeZone: .gmt, now: { time }), base)
    }

    private func bodies(_ base: URL) throws -> [PastSessionRequest] {
        try StubURLProtocol.recorded(for: base).filter { $0.url?.path() == "/api/v1/me/sessions/past" }
            .map { try JSONDecoder().decode(PastSessionRequest.self, from: $0.httpBody ?? Data()) }
    }

    @Test func untilAStartIsPickedTheSessionEndedJustNow() {
        let (model, _) = model { _ in (404, Data()) }
        #expect(model.start == now.addingTimeInterval(-90 * 60 - 30), "a whole minute")
        model.pick(length: 120)
        #expect(model.start == now.addingTimeInterval(-120 * 60 - 30))
        let picked = now.addingTimeInterval(-86_400)
        model.pick(start: picked)
        model.pick(length: 60)
        #expect(model.start == picked)
    }

    @Test func aLengthOutOfRangeOrAnEndAheadIsNotSent() async {
        let (model, base) = model { _ in (200, Self.answer) }
        model.typeLength()
        for typed in ["", "9", "721", "abc"] {
            model.type(length: typed)
            await model.add()
            #expect(model.error == "A session lasts between 10 minutes and 12 hours.")
        }
        model.pick(start: now.addingTimeInterval(-30 * 60))
        model.pick(length: 60)
        await model.add()
        #expect(model.error?.hasPrefix("This session would end in the future.") == true)
        #expect(StubURLProtocol.recorded(for: base).isEmpty && model.added == nil)
    }

    @Test func theSameTimesKeepTheirKeyOthersAreAnotherSession() async throws {
        let isDown = Mutex(true)
        let (session, base) = StubURLProtocol.session { _ in isDown.withLock { $0 } ? (502, Data()) : (200, Self.answer) }
        var time = now
        let service = APIActivityService(client: APIClient(baseURL: base, session: session))
        let model = PastSessionModel(service: service, timeZone: .gmt, now: { time })
        await model.add()
        // The clock goes on, the start does not: the instance may have a session with it.
        time += 60
        model.pick(length: 60)
        await model.add()
        time += 60
        model.pick(length: 90)
        isDown.withLock { $0 = false }
        await model.add()
        #expect(model.added != nil && model.error == nil)
        await model.add()
        let sent = try bodies(base)
        // 90 minutes, 60 by mistake, 90 again: the first request once more.
        #expect(sent.count == 3 && sent[0] == sent[2] && sent[1].clientRequestId != sent[0].clientRequestId)
        #expect(sent[0].startedAt == "2026-12-23T05:45:00Z" && sent[0].minutes == 90)
    }

    @Test func aLostAnswerIsStillSaidAfterATryThatNeverLeft() async {
        let status = Mutex(502)
        let (model, _) = model { _ in (status.withLock { $0 }, Data()) }
        await model.add()
        let lost = "No answer came, so the session may not be added. Please try again with the same times: it won't be added twice."
        #expect(model.error == lost)
        status.withLock { $0 = 429 }
        await model.add()
        #expect(model.error == lost)
        // Other times were never sent: that session is plainly not added.
        model.pick(length: 60)
        await model.add()
        #expect(model.error == "The session was not added: too many requests. Wait a moment and try again.")
    }

    @Test func aRefusalWithoutWordsDoesNotBlameTheConnection() async {
        let (model, _) = model { _ in (404, Data()) }
        await model.add()
        #expect(model.error == "The session was not added: the instance refused it.")
    }

    @Test func attemptsAreAskedOnlyForASessionHealthMayGet() throws {
        let world = HealthSaveWorld()
        let session = HealthEndedSession(start: HealthTestData.ago(100), end: HealthTestData.ago(40))
        #expect(!world.saver.mayWrite(session, world.service), "saving is off")
        try world.switchOn()
        #expect(world.saver.mayWrite(session, world.service))
        let earlier = HealthEndedSession(start: HealthTestData.ago(1_500), end: HealthTestData.ago(1_400))
        #expect(!world.saver.mayWrite(earlier, world.service))
    }

    @Test func itsClimbsBelongToItAndHealthHearsOfThem() async throws {
        let (model, base) = model { $0.hasSuffix("/past") ? (200, Self.answer) : (200, Self.climb) }
        #expect(model.ended == nil)
        await model.add()
        let pad = try #require(model.pad)
        pad.pick("6B")
        await pad.log(.send)
        let sent = try #require(StubURLProtocol.recorded(for: base).last?.httpBody)
        #expect(try JSONDecoder().decode(GradeClimbRequest.self, from: sent).sessionId?.uuidString.lowercased() == Self.session)
        let ended = try #require(model.ended)
        #expect(ended.end.timeIntervalSince(ended.start) == 7_200 && ended.logged == 1)
        #expect(ended.activity?.uuidString.lowercased() == Self.activity)
        await pad.undo()
        #expect(pad.climbs.isEmpty && model.ended?.logged == 0)
    }

    @Test func aRefusalIsSaidInTheInstancesWords() async {
        let (model, _) = model { _ in (400, Data(#"{"message":"Too early."}"#.utf8)) }
        await model.add()
        #expect(model.error == "The session was not added. Too early." && model.pad == nil)
    }
}

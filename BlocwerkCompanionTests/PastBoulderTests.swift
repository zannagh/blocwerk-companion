import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// A past session in a gym with the boulders one did that day.
@MainActor
struct PastBoulderTests {
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!
    private nonisolated static let open = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000c101")!
    private nonisolated static let sent = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000c102")!
    private nonisolated static let other = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000c103")!
    private let now = Date(timeIntervalSince1970: 1_798_010_130) // 08:15:30 in Berlin on 23 December 2026
    private let berlin = TimeZone(identifier: "Europe/Berlin")!

    private nonisolated static func day(_ day: String = "2026-12-23") -> Data {
        func boulder(_ id: UUID, _ logged: String) -> String {
            #"{"id":"\#(id)","name":"Red","grade":"6A","holdColor":"red","setOn":null,"place":{"x":1,"y":2},"isGone":false,"loggedThatDay":\#(logged)}"#
        }
        let boulders = [boulder(open, #""Campus""#), boulder(sent, #""Send""#), boulder(other, "null")].joined(separator: ",")
        return Data(#"{"day":"\#(day)","sections":[{"id":"\#(gym)","name":"Cave","boulders":[\#(boulders)]}]}"#.utf8)
    }

    private nonisolated static let answer = Data(#"""
        {"session":{"id":"6b1b0c2e-1111-4a6f-9c11-00000000d001","wallId":null,"startedAt":"2026-12-22T17:00:00+00:00","endedAt":"2026-12-22T19:00:00+00:00","wallName":null,"project":null,"closesAt":null,"gymId":null,"gymName":null,"place":"none"},
        "activity":null}
        """#.utf8)

    private func model(_ answers: @escaping @Sendable (URLRequest) -> (Int, Data)) -> (PastSessionModel, URL) {
        let (session, base) = StubURLProtocol.session(answers)
        let client = APIClient(baseURL: base, session: session)
        let time = now
        let model = PastSessionModel(
            service: APIActivityService(client: client), gymId: Self.gym, gyms: APIGymService(client: client),
            timeZone: berlin, now: { time })
        return (model, base)
    }

    private func saved(_ base: URL) throws -> [PastSessionRequest] {
        try StubURLProtocol.recorded(for: base).filter { $0.url?.path() == "/api/v1/me/sessions/past" }
            .map { try JSONDecoder().decode(PastSessionRequest.self, from: $0.httpBody ?? Data()) }
    }

    private func asked(_ base: URL) -> [String] {
        StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "GET" }.compactMap { $0.url?.query() }
    }

    /// The day as read, with its model.
    private func read(_ model: PastSessionModel) async throws -> (PastBouldersModel, [GymDayBoulder]) {
        let boulders = try #require(model.boulders)
        await boulders.read(model.day)
        guard case .read(let day) = boulders.state else {
            throw URLError(.badServerResponse)
        }
        return (boulders, day.boulders)
    }

    @Test func theDayIsDecodedAndAnUnknownResultIsNone() async throws {
        let (model, _) = model { _ in (200, Self.day()) }
        let (_, list) = try await read(model)
        #expect(list.map(\.loggedThatDay) == [nil, .send, nil])
        #expect(list[0].place == GymMapPoint(x: 1, y: 2) && !list[0].isGone)
    }

    @Test func withoutTheRouteThePageAndTheRequestAreAsBefore() async throws {
        let (model, base) = model { $0.httpMethod == "GET" ? (404, Data()) : (200, Self.answer) }
        await model.boulders?.read(model.day)
        #expect(model.boulders?.state == .nothing)
        await model.add()
        #expect(model.added != nil)
        let body = try #require(StubURLProtocol.recorded(for: base).last?.httpBody)
        #expect(!String(decoding: body, as: UTF8.self).contains("boulders"))
    }

    @Test func theDayAndTheOffsetAreThePhonesAtThatInstant() throws {
        let lateUTC = Date(timeIntervalSince1970: 1_797_982_200) // 23:30 UTC on 22 December
        #expect(CalendarDay.today(now: lateUTC, in: berlin).text == "2026-12-23")
        #expect(CalendarDay.today(now: lateUTC, in: .gmt).text == "2026-12-22")
        #expect(PastSessionRequest(start: lateUTC, minutes: 60, timeZone: berlin).startedAt == "2026-12-23T00:30:00+01:00")
        let summer = Date(timeIntervalSince1970: 1_782_900_000)
        #expect(PastSessionRequest(start: summer, minutes: 60, timeZone: berlin).startedAt == "2026-07-01T12:00:00+02:00")
        let style = Date.ISO8601FormatStyle(timeZoneSeparator: .colon)
        #expect(try Date("2026-12-23T00:30:00+01:00", strategy: style) == lateUTC)
    }

    @Test func theDayIsReadAgainWhenTheDayChangesNotTheTime() async {
        let (model, base) = model { _ in (200, Self.day()) }
        await model.boulders?.read(model.day)
        model.pick(start: model.start.addingTimeInterval(-3_600))
        await model.boulders?.read(model.day)
        #expect(asked(base) == ["day=2026-12-23"])
        model.pick(start: model.start.addingTimeInterval(-86_400))
        await model.boulders?.read(model.day)
        #expect(asked(base) == ["day=2026-12-23", "day=2026-12-22"])
    }

    @Test func aLateAnswerForAnotherDayIsDropped() async throws {
        let (session, base) = HeldURLProtocol.session(answering: Data())
        let service = APIGymService(client: APIClient(baseURL: base, session: session))
        let boulders = PastBouldersModel(gymId: Self.gym, service: service)
        let slow = Task { await boulders.read(CalendarDay(year: 2026, month: 12, day: 22)) }
        #expect(try await waits(until: { HeldURLProtocol.waiting(at: base) == 1 }))
        let fast = Task { await boulders.read(CalendarDay(year: 2026, month: 12, day: 23)) }
        #expect(try await waits(until: { HeldURLProtocol.waiting(at: base) == 2 }))
        HeldURLProtocol.release(base, query: "day=2026-12-23", answering: Self.day())
        await fast.value
        HeldURLProtocol.release(base, query: "day=2026-12-22", answering: Self.day("2026-12-22"))
        await slow.value
        guard case .read(let day) = boulders.state else {
            Issue.record("not read")
            return
        }
        #expect(day.day.text == "2026-12-23")
    }

    @Test func aFailedReadDropsThePicks() async throws {
        let isDown = Mutex(false)
        let (model, _) = model { _ in isDown.withLock { $0 } ? (502, Data()) : (200, Self.day()) }
        let (boulders, list) = try await read(model)
        boulders.picks.set(list[0], .send)
        isDown.withLock { $0 = true }
        await boulders.read(CalendarDay(year: 2026, month: 12, day: 1))
        #expect(boulders.state == .failed && boulders.picks.isEmpty)
    }

    @Test func aFailedDayIsReadAgainWhenAsked() async throws {
        let isDown = Mutex(true)
        let (model, base) = model { _ in isDown.withLock { $0 } ? (502, Data()) : (200, Self.day()) }
        let boulders = try #require(model.boulders)
        await boulders.read(model.day)
        #expect(boulders.state == .failed)
        isDown.withLock { $0 = false }
        await boulders.readAgain()
        guard case .read = boulders.state else {
            Issue.record("not read")
            return
        }
        await boulders.readAgain()
        #expect(asked(base) == ["day=2026-12-23", "day=2026-12-23"])
    }

    /// The day can arrive after the lost try, and what is picked then makes it another session.
    @Test func aTryLostWithoutPicksAsksForTheSameBouldersToo() async throws {
        let (model, base) = model { $0.httpMethod == "GET" ? (200, Self.day()) : (502, Data()) }
        await model.add()
        #expect(model.error?.contains("the same times and boulders:") == true)
        let (boulders, list) = try await read(model)
        boulders.picks.set(list[0], .send)
        await model.add()
        let sent = try saved(base)
        #expect(sent.count == 2 && sent[0].boulders == nil && sent[1].clientRequestId != sent[0].clientRequestId)
    }

    @Test func keepOnlyDropsWhatDidNotHangAndWhatIsDone() async throws {
        let (model, _) = model { _ in (200, Self.day()) }
        let (_, list) = try await read(model)
        let gone = GymDayBoulder(id: UUID(), name: "Old", grade: nil, holdColor: nil, setOn: nil, place: nil, isGone: true)
        var picks = PastPicks()
        for boulder in list + [gone] {
            picks.set(boulder, .attempt)
        }
        picks.keepOnly(GymDay(day: model.day, sections: [GymDaySection(id: Self.gym, name: "Cave", boulders: list)]))
        #expect(picks.all.map(\.boulder.id) == [Self.open, Self.other])
        #expect(PastPicks.isDone(list[1]) && !PastPicks.isDone(list[0]))
    }

    @Test func theSamePicksKeepTheirKeyAndALostAnswerSendsThemAgain() async throws {
        let isDown = Mutex(true)
        let (model, base) = model { request in
            if request.httpMethod == "GET" {
                return (200, Self.day())
            }
            return isDown.withLock { $0 } ? (502, Data()) : (200, Self.answer)
        }
        let (boulders, list) = try await read(model)
        boulders.picks.set(list[0], .send)
        boulders.picks.set(list[2], .flash)
        await model.add()
        #expect(model.error?.contains("the same times and boulders:") == true)
        boulders.picks.clear()
        boulders.picks.set(list[2], .flash)
        boulders.picks.set(list[0], .send)
        await model.add()
        boulders.picks.set(list[0], .attempt)
        isDown.withLock { $0 = false }
        await model.add()
        let sent = try saved(base)
        #expect(sent.count == 3 && sent[0] == sent[1] && sent[2].clientRequestId != sent[0].clientRequestId)
        #expect(Set(sent[0].boulders?.map(\.type) ?? []) == [.send, .flash])
        #expect(model.ended?.logged == 2)
    }

    @Test func theDotsShowTheDaysResultOnly() async throws {
        let (model, _) = model { _ in (200, Self.day()) }
        let (_, list) = try await read(model)
        #expect(list.map { $0.onMap(best: $0.loggedThatDay).myBest } == [nil, .send, nil])
        #expect(list[0].onMap(best: .flash).myBest == .flash)
    }
}

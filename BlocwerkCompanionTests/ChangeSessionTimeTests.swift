import Foundation
import Testing
@testable import Blocwerk

/// Changing the day or length of a session added afterwards: what is sent to which route, what comes back, how a refusal
/// reads, when the button is hidden, and what Undo sends.
@MainActor
struct ChangeSessionTimeTests {
    private nonisolated static let id = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000e001")!
    private let now = Date(timeIntervalSince1970: 1_798_010_130) // 07:15:30 UTC (08:15:30 in Berlin) on 23 December 2026
    private let start = Date(timeIntervalSince1970: 1_797_588_000) // 10:00 UTC on 18 December 2026

    private nonisolated static func answer(
        held: String = #","held":0"#, canUndo: String = #","canUndo":true"#, message: String = "Moved to Fri 18 Dec, 10:00 – 11:30."
    ) -> Data {
        Data(#"""
            {"session":{"id":"\#(id)","wallId":null,"startedAt":"2026-12-18T10:00:00+00:00","endedAt":"2026-12-18T11:30:00+00:00"},
            "from":{"startedAt":"2026-12-19T09:30:00+01:00","minutes":75}\#(held)\#(canUndo),"message":"\#(message)"}
            """#.utf8)
    }

    private nonisolated static func refusal(_ message: String) -> Data {
        Data(#"{"message":"\#(message)"}"#.utf8)
    }

    private func service(_ answers: @escaping @Sendable (URLRequest) -> (Int, Data)) -> (APIActivityService, URL) {
        SessionTimeSupport.shared.forget()
        let (session, base) = StubURLProtocol.session(answers)
        return (APIActivityService(client: APIClient(baseURL: base, session: session)), base)
    }

    private func model(
        with service: APIActivityService, minutes: Int = 90, zone: TimeZone = .gmt
    ) -> ChangeSessionTimeModel {
        let time = now
        let target = SessionTimeTarget(id: Self.id, startedAt: start, endedAt: start.addingTimeInterval(Double(minutes) * 60))
        return ChangeSessionTimeModel(target: target, service: service, zone: zone, now: { time })
    }

    private func body(of request: URLRequest) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any])
    }

    // MARK: What is sent

    @Test func theSheetStartsFromTheSessionsOwnValues() {
        let (api, _) = service { _ in (200, Self.answer()) }
        let preset = model(with: api, minutes: 120)
        #expect(preset.times.start == start && preset.times.minutes == 120 && !preset.times.isTyped)
        let typed = model(with: api, minutes: 75)
        #expect(typed.times.minutes == 75 && typed.times.isTyped, "a length that is no button is typed")
    }

    @Test func moveSendsTheStartWithTheOffsetAndTheMinutes() async throws {
        let (api, base) = service { _ in (200, Self.answer()) }
        let sheet = model(with: api, zone: TimeZone(identifier: "Europe/Berlin")!)
        sheet.times.pick(start: Date(timeIntervalSince1970: 1_797_588_030)) // 10:00:30 UTC, 11:00:30 in Berlin
        sheet.times.pick(length: 60)
        _ = await sheet.move()
        let sent = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(sent.httpMethod == "PUT" && sent.url?.path() == "/api/v1/me/sessions/\(Self.id.uuidString.lowercased())/time")
        let sentBody = try body(of: sent)
        #expect(sentBody["startedAt"] as? String == "2026-12-18T11:00:00+01:00", "to the minute, with the phone's offset")
        #expect(sentBody["minutes"] as? Int == 60)
        #expect(Set(sentBody.keys) == ["startedAt", "minutes"])
    }

    @Test func aFutureEndOrAnOddLengthIsNotSent() async {
        let (api, base) = service { _ in (200, Self.answer()) }
        let sheet = model(with: api)
        sheet.times.pick(start: now)
        #expect(await sheet.move() == nil && sheet.times.error != nil, "it would end in the future")
        sheet.times.pick(start: start)
        sheet.times.typeLength()
        sheet.times.type(length: "5")
        #expect(await sheet.move() == nil && sheet.times.error == "A session lasts between 10 minutes and 12 hours.")
        #expect(StubURLProtocol.recorded(for: base).isEmpty)
        #expect(MoveClimbModel.earliest == Date(timeIntervalSince1970: 946_684_800), "the picker starts in 2000")
    }

    // MARK: What comes back

    @Test func theAnswerIsReadWithItsHeldCountAndSentence() throws {
        let sentence = "Moved to Fri 18 Dec, 10:00 – 11:30. 2 climbs were after the new end and now sit at it."
        let moved = try DocumentDecoder.decode(
            SessionTimeMove.self, from: Self.answer(held: #","held":2"#, canUndo: #","canUndo":false"#, message: sentence))
        #expect(moved.held == 2 && !moved.canUndo && moved.undoOffer == nil)
        #expect(moved.message == sentence, "shown as it comes")
        #expect(moved.session.id == Self.id && moved.from == SessionTimeRequest(startedAt: "2026-12-19T09:30:00+01:00", minutes: 75))
    }

    @Test func anAnswerWithoutHeldIsNone() throws {
        let moved = try DocumentDecoder.decode(SessionTimeMove.self, from: Self.answer(held: ""))
        #expect(moved.held == 0 && moved.canUndo && moved.undoOffer == moved)
    }

    @Test func withoutCanUndoThereIsNoUndo() throws {
        let moved = try DocumentDecoder.decode(SessionTimeMove.self, from: Self.answer(canUndo: ""))
        #expect(!moved.canUndo && moved.undoOffer == nil)
    }

    @Test func undoSendsFromAsItCame() async throws {
        let (api, base) = service { _ in (200, Self.answer()) }
        let moved = try #require(await model(with: api).move())
        let said = await ChangeSessionTimeModel.moveBack(moved, of: Self.id, using: api)
        #expect(said.text == "Moved back." && said.session?.id == Self.id)
        let sent = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(sent.httpMethod == "PUT" && sent.url?.path().hasSuffix("/time") == true)
        let sentBody = try body(of: sent)
        #expect(sentBody["startedAt"] as? String == "2026-12-19T09:30:00+01:00" && sentBody["minutes"] as? Int == 75)
    }

    @Test func aFailedUndoSaysWhy() async throws {
        let (api, _) = service { _ in (409, Self.refusal("The session changed meanwhile. Please try again.")) }
        let moved = try DocumentDecoder.decode(SessionTimeMove.self, from: Self.answer())
        let said = await ChangeSessionTimeModel.moveBack(moved, of: Self.id, using: api)
        #expect(said.text == "The session changed meanwhile. Please try again." && said.session == nil)
    }

    // MARK: Refusals

    @Test(arguments: [
        (400, "Only a session added afterwards can change its day or length."),
        (400, "This session's times come from Apple Health."),
        (400, "This entry holds more than this session."), (400, "You already have a session at Blockhaus then."),
        (403, "A climb of this session is in Slab, which is closed now. Nothing was changed."),
        (403, "You can't add anything here right now."), (404, "Session not found."),
        (409, "The session changed meanwhile. Please try again."),
    ])
    func aRefusalShowsInTheServersWords(status: Int, message: String) async {
        let (api, base) = service { _ in (status, Self.refusal(message)) }
        let sheet = model(with: api)
        let moved = await sheet.move()
        #expect(moved == nil && sheet.error == message)
        #expect(!SessionTimeSupport.shared.isOlder(api), "a worded 404 is a refusal, not an older server")
        #expect(StubURLProtocol.recorded(for: base).count == 1, "nothing is tried again")
    }

    @Test func anUnreadableAnswerAfterTheSendIsNotAnErrorLine() async {
        let (api, base) = service { _ in (200, Data(#"{"unexpected":true}"#.utf8)) }
        let sheet = model(with: api)
        let moved = await sheet.move()
        #expect(moved == nil && sheet.answerUnreadable && sheet.error == nil)
        #expect(StubURLProtocol.recorded(for: base).count == 1)
    }

    @Test func aFailureBeforeAnyAnswerKeepsTheSheetOpenAndSaysSo() async {
        let (api, _) = service { _ in (StubURLProtocol.offline, Data()) }
        let sheet = model(with: api)
        _ = await sheet.move()
        #expect(!sheet.answerUnreadable && sheet.error == ChangeSessionTimeModel.offlineMessage)
    }

    @Test func noConnectionSaysSoAndSendsOnlyOnce() async {
        let (api, base) = service { _ in (StubURLProtocol.offline, Data()) }
        let sheet = model(with: api)
        #expect(await sheet.move() == nil && sheet.error == ChangeSessionTimeModel.offlineMessage && !sheet.isBusy)
        #expect(StubURLProtocol.recorded(for: base).count == 1)
    }

    // MARK: An older server

    @Test(arguments: [404, 405])
    func aBareAnswerHidesTheButtonForTheRun(status: Int) async {
        let (api, _) = service { _ in (status, Data()) }
        #expect(!SessionTimeSupport.shared.isOlder(api))
        let sheet = model(with: api)
        _ = await sheet.move()
        #expect(SessionTimeSupport.shared.isOlder(api) && sheet.error == ChangeSessionTimeModel.olderMessage)
        SessionTimeSupport.shared.forget()
        #expect(!SessionTimeSupport.shared.isOlder(api), "found again after a restart")
    }

    // MARK: Where the button shows

    @Test func anActivityOffersItOnlyForASessionAddedAfterwards() throws {
        func targets(_ extra: String) throws -> [SessionTimeTarget] {
            let json = #"{"id":"\#(Self.id)","startedAt":"2026-12-18T10:00:00+00:00","durationMinutes":90,"durationIsManual":false,"boulders":[],"hangboard":[],"pullups":[],"wallName":null\#(extra)}"#
            let detail = try DocumentDecoder.decode(ActivityDetail.self, from: Data(json.utf8))
            return ActivitySessionRef.timeTarget(of: detail.sessions).map { [$0] } ?? []
        }
        let past = #"{"id":"\#(Self.id)","addedAfterwards":true,"startedAt":"2026-12-18T10:00:00+00:00","endedAt":"2026-12-18T11:30:00+00:00"}"#
        let live = #"{"id":"\#(UUID())","addedAfterwards":false,"startedAt":"2026-12-18T10:00:00+00:00","endedAt":"2026-12-18T11:30:00+00:00"}"#
        #expect(try targets("").isEmpty, "an instance that does not name its sessions")
        #expect(try targets(#","sessions":[\#(live)]"#).isEmpty)
        #expect(try targets(#","sessions":[]"#).isEmpty)
        #expect(try targets(#","sessions":[\#(live),\#(past)]"#).isEmpty, "two sessions: the instance refuses")
        #expect(try targets(#","sessions":[\#(past),\#(past)]"#).isEmpty)
        let offered = try targets(#","sessions":[\#(past)]"#)
        #expect(offered.map(\.id) == [Self.id] && offered.first?.minutes == 90)
    }

    @Test(arguments: [
        #","sessions":[{"sessionId":"6b1b0c2e-1111-4a6f-9c11-00000000e001","addedAfterwards":true}]"#,
        #","sessions":"none""#, #","sessions":{"id":1}"#, #","sessions":null"#,
    ])
    func aForeignShapeOfSessionsNeverBreaksTheActivity(extra: String) throws {
        let detail = try decodeActivity(extra)
        #expect((detail.sessions ?? []).isEmpty && detail.durationMinutes == 90)
    }

    @Test func oneBadSessionIsDroppedAndTheGoodOneStays() throws {
        let good = #"{"id":"\#(Self.id)","addedAfterwards":true,"startedAt":"2026-12-18T10:00:00+00:00","endedAt":"2026-12-18T11:30:00+00:00"}"#
        let detail = try decodeActivity(#","sessions":[{"sessionId":"x"},\#(good),{"id":"nope"},7]"#)
        #expect(detail.sessions?.map(\.id) == [Self.id])
    }

    private func decodeActivity(_ extra: String) throws -> ActivityDetail {
        let json = #"{"id":"\#(Self.id)","startedAt":"2026-12-18T10:00:00+00:00","durationMinutes":90,"durationIsManual":false,"boulders":[],"hangboard":[],"pullups":[],"wallName":null\#(extra)}"#
        return try DocumentDecoder.decode(ActivityDetail.self, from: Data(json.utf8))
    }

    @Test func anInstanceWithoutTheRouteRefusesWithoutGuessing() async {
        let older = FixtureOlderService()
        await #expect(throws: APIError.status(404)) {
            _ = try await older.changeSessionTime(Self.id, to: SessionTimeRequest(startedAt: "2026-12-19T10:00:00Z", minutes: 60))
        }
    }
}

/// A double that has no route for it: the protocol's own answer.
private struct FixtureOlderService: SessionTimeService {}

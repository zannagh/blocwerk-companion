import Foundation
import Testing
@testable import Blocwerk

/// Changing the day of one's own climb: what is sent to which route, what comes back, how a refusal reads, and when
/// "Change" is hidden.
@MainActor
struct MoveClimbTests {
    private nonisolated static let climb = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000f001")!
    private nonisolated static let sentence = "The entry of Mon 21 Dec was left empty and is removed; Undo does not bring it back."
    private let now = Date(timeIntervalSince1970: 1_798_010_130) // 07:15:30 UTC (08:15:30 in Berlin) on 23 December 2026

    private nonisolated static func answer(message: String = "Moved to Sat 19 Dec at Blockhaus.", removed: Bool = false) -> Data {
        Data(#"""
            {"logId":"\#(climb)","from":"2026-12-21T16:43:00+00:00","fromIsWallClock":true,
            "to":"2026-12-19T18:00:00+00:00","toIsWallClock":true,"activityId":"\#(UUID())","sessionId":null,
            "oldRemoved":\#(removed),"message":"\#(message)"}
            """#.utf8)
    }

    private nonisolated static func refusal(_ message: String) -> Data {
        Data(#"{"message":"\#(message)"}"#.utf8)
    }

    private func service(_ answers: @escaping @Sendable (URLRequest) -> (Int, Data)) -> (APIActivityService, URL) {
        ClimbMoveSupport.shared.forget()
        let (session, base) = StubURLProtocol.session(answers)
        return (APIActivityService(client: APIClient(baseURL: base, session: session)), base)
    }

    private func model(
        _ kind: ClimbKind, with service: APIActivityService, zone: TimeZone = .gmt
    ) -> MoveClimbModel {
        let target = ClimbMoveTarget(id: Self.climb, kind: kind, type: .send, grade: kind == .gymAscent ? "6B" : nil)
        let time = now
        return MoveClimbModel(target: target, service: service, zone: zone, now: { time })
    }

    private func body(of request: URLRequest) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any])
    }

    // MARK: What is sent

    @Test func aTickGoesToTheAttemptRouteAsThePickedClockTime() async throws {
        let (api, base) = service { _ in (200, Self.answer()) }
        let sheet = model(.attempt, with: api, zone: TimeZone(identifier: "Europe/Berlin")!)
        sheet.picked = Date(timeIntervalSince1970: 1_797_696_000 + 30) // 16:00:30 UTC, 17:00:30 in Berlin on 19 December
        _ = await sheet.move()
        let sent = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(sent.httpMethod == "PUT" && sent.url?.path() == "/api/v1/me/attempts/\(Self.climb.uuidString.lowercased())/time")
        let sentBody = try body(of: sent)
        #expect(sentBody["at"] as? String == "2026-12-19T17:00:00+01:00", "the picked clock time to the minute, in the profile's zone")
        #expect(sentBody["timeIsWallClock"] as? Bool == true)
        #expect(Set(sentBody.keys) == ["at", "timeIsWallClock"])
    }

    @Test func aClimbByGradeGoesToTheGymAscentRouteAsAnInstant() async throws {
        let (api, base) = service { _ in (200, Self.answer()) }
        let sheet = model(.gymAscent, with: api)
        _ = await sheet.move()
        let sent = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(sent.httpMethod == "PUT" && sent.url?.path() == "/api/v1/me/gym-ascents/\(Self.climb.uuidString.lowercased())/time")
        let sentBody = try body(of: sent)
        #expect(sentBody["timeIsWallClock"] as? Bool == false)
        #expect(sentBody["at"] as? String == "2026-12-23T07:15:00Z", "now, to the minute")
    }

    @Test func thePickerStopsAtNowAndStartsIn2000() {
        let (api, _) = service { _ in (200, Self.answer()) }
        let sheet = model(.attempt, with: api)
        #expect(sheet.latest == Date(timeIntervalSince1970: 1_798_010_100))
        #expect(MoveClimbModel.earliest == Date(timeIntervalSince1970: 946_684_800))
    }

    // MARK: What comes back

    @Test func theAnswerIsReadWithItsMessageAsItIs() async throws {
        let (api, _) = service { _ in (200, Self.answer(message: "Moved to Sat 19 Dec at Blockhaus. \(Self.sentence)", removed: true)) }
        let moved = try #require(await model(.attempt, with: api).move())
        #expect(moved.logId == Self.climb && moved.oldRemoved && moved.sessionId == nil)
        #expect(moved.from == "2026-12-21T16:43:00+00:00" && moved.fromIsWallClock && moved.toIsWallClock)
        #expect(moved.message == "Moved to Sat 19 Dec at Blockhaus. " + Self.sentence, "the second sentence is shown as it comes")
    }

    @Test func undoSendsTheOldTimeWithItsOldConvention() async throws {
        let (api, base) = service { _ in (200, Self.answer()) }
        let moved = try #require(await model(.attempt, with: api).move())
        let target = ClimbMoveTarget(id: Self.climb, kind: .attempt, type: .send)
        let said = await MoveClimbModel.moveBack(moved, of: target, using: api)
        #expect(said == "Moved back.")
        let sent = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(sent.httpMethod == "PUT" && sent.url?.path().hasSuffix("/time") == true)
        let sentBody = try body(of: sent)
        #expect(sentBody["at"] as? String == "2026-12-21T16:43:00+00:00" && sentBody["timeIsWallClock"] as? Bool == true)
    }

    @Test func aFailedUndoSaysWhy() async throws {
        let (api, _) = service { _ in (400, Self.refusal("A climb cannot be moved into the future.")) }
        let moved = try DocumentDecoder.decode(ClimbMove.self, from: Self.answer())
        let said = await MoveClimbModel.moveBack(moved, of: ClimbMoveTarget(id: Self.climb, kind: .gymAscent, type: .send), using: api)
        #expect(said == "A climb cannot be moved into the future.")
    }

    // MARK: Refusals

    @Test(arguments: [
        (400, "at is required."), (400, "A climb cannot be moved into the future."),
        (400, "A climb cannot be moved to before 2000."), (400, "This boulder was not there on that day."),
        (403, "Terms not accepted."), (404, "Boulder not found"),
        (409, "The climb changed meanwhile. Please try again."),
    ])
    func aRefusalShowsInTheServersWords(status: Int, message: String) async {
        let (api, base) = service { _ in (status, Self.refusal(message)) }
        let sheet = model(.attempt, with: api)
        let moved = await sheet.move()
        #expect(moved == nil && sheet.error == message && !sheet.isGone)
        #expect(!ClimbMoveSupport.shared.isOlder(api), "a 404 with a sentence is a refusal, not an older server")
        #expect(StubURLProtocol.recorded(for: base).count == 1, "nothing is tried again")
    }

    @Test func aClimbThatIsGoneSaysSoAndAsksForTheListAgain() async {
        let (api, _) = service { _ in (404, Self.refusal("Climb not found.")) }
        let sheet = model(.gymAscent, with: api)
        _ = await sheet.move()
        #expect(sheet.error == "This climb is not there any more." && sheet.isGone)
        #expect(!ClimbMoveSupport.shared.isOlder(api))
    }

    @Test func tooManyRequestsStayASentence() async {
        let (api, _) = service { _ in (429, Data()) }
        let sheet = model(.attempt, with: api)
        _ = await sheet.move()
        #expect(sheet.error == "The climb was not moved: too many requests. Wait a moment and try again.")
    }

    @Test func aSentenceOfItsOwnOn429IsShownAsItIs() async {
        let (api, _) = service { _ in (429, Self.refusal("Slow down.")) }
        let sheet = model(.attempt, with: api)
        _ = await sheet.move()
        #expect(sheet.error == "Slow down.")
    }

    @Test func noConnectionSaysSoAndSendsOnlyOnce() async {
        let (api, base) = service { _ in (StubURLProtocol.offline, Data()) }
        let sheet = model(.attempt, with: api)
        let moved = await sheet.move()
        #expect(moved == nil && sheet.error == MoveClimbModel.offlineMessage && !sheet.isBusy)
        #expect(StubURLProtocol.recorded(for: base).count == 1, "not kept to send later")
    }

    // MARK: An older server

    @Test(arguments: [404, 405])
    func aBareAnswerHidesChangeForTheRun(status: Int) async {
        let (api, _) = service { _ in (status, Data()) }
        #expect(!ClimbMoveSupport.shared.isOlder(api))
        let sheet = model(.attempt, with: api)
        _ = await sheet.move()
        #expect(ClimbMoveSupport.shared.isOlder(api))
        #expect(sheet.error == MoveClimbModel.olderMessage)
        ClimbMoveSupport.shared.forget()
        #expect(!ClimbMoveSupport.shared.isOlder(api), "found again after a restart")
    }

    @Test func anInstanceWithoutTheRoutesRefusesWithoutGuessing() async {
        let older = FixtureOlderService()
        await #expect(throws: APIError.status(404)) {
            _ = try await older.moveClimb(.attempt, id: Self.climb, to: ClimbMoveRequest(at: "2026-12-19T10:00:00Z", timeIsWallClock: true))
        }
    }
}

/// A double that has no routes for climbs: the protocol's own answer.
private struct FixtureOlderService: GradeClimbService {}

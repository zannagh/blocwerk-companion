import Foundation
import Testing
@testable import Blocwerk

/// "What you ticked" read from the session's activity or its day, and a live start refused while a past session is open
/// on the Activity tab: asked, not toasted.
@MainActor
struct PastTickedTests {
    private nonisolated static let id = "6b1b0c2e-1111-4a6f-9c11-00000000f001"
    private nonisolated static let activity = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000d001")!
    private nonisolated static let sentence = "You are still logging Thursday 24 December. Finish it on the website or in the newest app first."
    private static let start = Date(timeIntervalSince1970: 1_798_114_860)

    private nonisolated static func sessionData(activityId: String?) -> Data {
        let activity = activityId.map { #","activityId":"\#($0)""# } ?? ""
        return Data(#"""
            {"session":{"id":"\#(id)","wallId":null,"startedAt":"2026-12-24T12:21:00+00:00","endedAt":"2026-12-24T13:51:00+00:00",
            "gymId":null,"loggingOpenedAt":"2026-12-27T08:00:00Z","place":"none"\#(activity)}}
            """#.utf8)
    }

    private func stub(_ answers: @escaping @Sendable (URLRequest) -> (Int, Data)) -> (APIActivityService, URL) {
        let (session, base) = StubURLProtocol.session(answers)
        return (APIActivityService(client: APIClient(baseURL: base, session: session)), base)
    }

    private func session(activityId: UUID? = nil) -> ClimbingSession {
        ClimbingSession(
            id: UUID(uuidString: Self.id)!, wallId: nil, startedAt: Self.start, endedAt: Self.start.addingTimeInterval(5_400),
            loggingOpenedAt: .now, activityId: activityId)
    }

    private nonisolated static func tickedAnswers(_ request: URLRequest) -> (Int, Data) {
        let path = request.url?.path() ?? ""
        let boulder = #"{"boulderName":"\#(path.contains("activities") ? "Own activity" : "Whole day")","grade":"6A","bestResult":"Send","attemptCount":1}"#
        if path == ActivityPaths.activity(activity) {
            return (200, Data(#"{"id":"\#(activity)","startedAt":"2026-12-24T12:21:00Z","durationMinutes":90,"durationIsManual":false,"boulders":[\#(boulder)],"hangboard":[],"pullups":[],"wallName":null}"#.utf8))
        }
        if path.hasPrefix("/api/v1/me/days/") {
            return (200, Data(#"{"date":"2026-12-24","boulders":[\#(boulder)],"hangboard":[],"pullups":[],"sessionDurationMinutes":90}"#.utf8))
        }
        return (404, Data())
    }

    // MARK: The session's activity

    @Test func theActivityIdIsOptionalOnTheAnswer() throws {
        let with = try DocumentDecoder.decode(PastSessionAnswer.self, from: Self.sessionData(activityId: Self.activity.uuidString))
        #expect(with.session.activityId == Self.activity)
        let without = try DocumentDecoder.decode(PastSessionAnswer.self, from: Self.sessionData(activityId: nil))
        #expect(without.session.activityId == nil)
    }

    @Test func withAnActivityTheListIsThatActivitysBoulders() async {
        let (service, base) = stub(Self.tickedAnswers)
        let ticked = await session(activityId: Self.activity).ticked(using: service, zone: .gmt)
        #expect(ticked?.map(\.boulderName) == ["Own activity"])
        let paths = StubURLProtocol.recorded(for: base).map { $0.url?.path() ?? "" }
        #expect(paths == [ActivityPaths.activity(Self.activity)])
    }

    @Test func withoutOneItIsTheBouldersOfTheDay() async {
        let (service, base) = stub(Self.tickedAnswers)
        let ticked = await session().ticked(using: service, zone: .gmt)
        #expect(ticked?.map(\.boulderName) == ["Whole day"])
        #expect(StubURLProtocol.recorded(for: base).map { $0.url?.path() ?? "" } == ["/api/v1/me/days/2026-12-24"])
    }

    @Test func anActivityNotThereYetIsNoneTickedAndAFailedReadKeepsWhatIsShown() async {
        let (empty, _) = stub { _ in (404, Data()) }
        #expect(await session(activityId: Self.activity).ticked(using: empty, zone: .gmt) == [])
        let (offline, _) = stub { _ in (StubURLProtocol.offline, Data()) }
        #expect(await session(activityId: Self.activity).ticked(using: offline, zone: .gmt) == nil)
    }

    // MARK: A start refused on the Activity tab

    private func model(logging: Bool = true) -> (ActivityViewModel, URL, CallCount) {
        let finished = CallCount()
        let started = Data(#"{"id":"\#(UUID())","wallId":"\#(UUID())","startedAt":"2026-12-27T09:00:00+00:00","endedAt":null}"#.utf8)
        let (service, base) = stub { request in
            switch request.url?.path() ?? "" {
            case ActivityPaths.sessions, ActivityPaths.gradeSessions:
                // A wall's start is refused with 409, the start of a gym or of no place with 400.
                let status = request.url?.path() == ActivityPaths.sessions ? 409 : 400
                return finished.value == 0 ? (status, Data(#"{"message":"\#(Self.sentence)"}"#.utf8)) : (200, started)
            case ActivityPaths.loggingSession:
                return logging && finished.value == 0 ? (200, Self.sessionData(activityId: nil)) : (404, Data())
            case ActivityPaths.finishLogging(UUID(uuidString: Self.id)!):
                finished.next()
                return (200, Self.sessionData(activityId: nil))
            default:
                return (404, Data())
            }
        }
        return (ActivityViewModel(service: service), base, finished)
    }

    private let wall = MeWall(id: UUID(), name: "Home Wall", memberCount: 1, hasPhoto: false, photoSha: nil)

    @Test func aWallStartRefusedWhileLoggingAsksInsteadOfShowingANotice() async {
        let (model, base, _) = model()
        let started = await model.startSession(on: wall)
        #expect(!started && model.notice == nil)
        #expect(model.blocking?.id == UUID(uuidString: Self.id))
        let posts = StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "POST" }.map { $0.url?.path() ?? "" }
        #expect(posts == [ActivityPaths.sessions], "nothing is finished by itself")
        model.keepLogging()
        #expect(model.blocking == nil && model.notice == nil)
    }

    @Test func finishAndStartFinishesThenStartsTheSameWall() async {
        let (model, base, _) = model()
        _ = await model.startSession(on: wall)
        let started = await model.finishPastAndStart()
        #expect(started && model.blocking == nil && model.notice == nil)
        let posts = StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "POST" }.map { $0.url?.path() ?? "" }
        #expect(posts == [ActivityPaths.sessions, ActivityPaths.finishLogging(UUID(uuidString: Self.id)!), ActivityPaths.sessions])
    }

    @Test func aGradeStartIsAskedAboutToo() async {
        let (model, _, _) = model()
        let started = await model.startGradeSession(replacing: nil)
        #expect(!started && model.notice == nil && model.blocking != nil)
    }

    @Test func aRefusalThatIsNotAboutALoggingSessionIsAStillANotice() async {
        let (model, _, _) = model(logging: false)
        _ = await model.startSession(on: wall)
        #expect(model.blocking == nil && model.notice == Self.sentence)
    }
}

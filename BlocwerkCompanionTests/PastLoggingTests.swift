import Foundation
import Testing
@testable import Blocwerk

/// A past session open for logging: the red dot tab, finishing it, and the refusals of a live start.
@MainActor
struct PastLoggingTests {
    private nonisolated static let id = "6b1b0c2e-1111-4a6f-9c11-00000000f001"
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000f0a1")!
    private nonisolated static let sentence = "You are still logging Thursday 24 December. Finish it on the website or in the newest app first."

    private nonisolated static func sessionData(opened: Bool) -> Data {
        Data(#"""
            {"session":{"id":"\#(id)","wallId":null,"startedAt":"2026-12-24T12:21:00+00:00","endedAt":"2026-12-24T13:51:00+00:00",
            "gymId":"\#(gym)","gymName":"Old Sawmill","loggingOpenedAt":\#(opened ? #""2026-12-27T08:00:00Z""# : "null"),"place":"gym"}}
            """#.utf8)
    }

    private nonisolated static let refusal = Data(#"{"message":"\#(sentence)"}"#.utf8)
    private let open = ClimbingSession(
        id: UUID(uuidString: id)!, wallId: nil, startedAt: Date(timeIntervalSince1970: 1_798_114_860),
        endedAt: Date(timeIntervalSince1970: 1_798_120_260), gymId: gym, gymName: "Old Sawmill", loggingOpenedAt: .now)

    private func stub(_ answers: @escaping @Sendable (URLRequest) -> (Int, Data)) -> (APIActivityService, URL) {
        let (session, base) = StubURLProtocol.session(answers)
        return (APIActivityService(client: APIClient(baseURL: base, session: session)), base)
    }

    private func paths(_ base: URL) -> [String] {
        StubURLProtocol.recorded(for: base).map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" }
    }

    // MARK: The tab

    @Test func theRedDotComesAfterTheLiveSessionAndTakesHomesPlace() {
        let bar = TabBarState()
        #expect(bar.items(signedIn: true) == [.tab(.walls), .tab(.activity), .home, .tab(.tools), .tab(.profile)])
        bar.logging.opened(open)
        #expect(bar.items(signedIn: true) == [.tab(.walls), .tab(.activity), .tab(.logging), .tab(.tools), .tab(.profile)])
        bar.changed(to: ClimbingSession(id: UUID(), wallId: UUID(), startedAt: .now, endedAt: nil))
        #expect(bar.items(signedIn: true).map(\.title) == ["Browse", "Activity", "Session", "Logging", "Tools", "Profile"])
        bar.reset()
        #expect(bar.logging.session == nil, "another instance or account knows nothing of it")
    }

    @Test func theDotsAreTheLiveAndTheLoggingItems() {
        #expect(BarItem.tab(.logging).isDot && BarItem.tab(.session).isDot && !BarItem.home.isDot)
        #expect(BarItem.tab(.logging).isLogging && !BarItem.tab(.session).isLogging)
    }

    @Test func theCardNamesTheDayTheTimesAndThePlace() {
        let noon = ClimbingSession(
            id: UUID(), wallId: nil, startedAt: Date(timeIntervalSince1970: 1_798_113_600),
            endedAt: Date(timeIntervalSince1970: 1_798_119_000), gymId: Self.gym, gymName: "Old Sawmill")
        #expect(noon.shortDay == "Thu 24 Dec" && noon.longDay == "Thursday 24 December")
        #expect(noon.placeAndLength == "Old Sawmill · 1h 30m")
    }

    // MARK: Finish logging

    @Test func finishingClosesItAndTellsTheOtherScreens() async {
        let (service, base) = stub { _ in (200, Self.sessionData(opened: false)) }
        let store = OpenPastSession()
        store.opened(open)
        await store.finish(using: service)
        #expect(store.session == nil && store.error == nil && !store.isFinishing)
        #expect(paths(base) == ["POST /api/v1/me/sessions/\(Self.id)/finish-logging"])
    }

    @Test func aSessionTheInstanceDoesNotKnowIsNotOpenAnyMore() async {
        let (service, _) = stub { _ in (404, Data()) }
        let store = OpenPastSession()
        store.opened(open)
        await store.finish(using: service)
        #expect(store.session == nil && store.error == nil)
    }

    @Test func aFinishThatDoesNotWorkKeepsTheDotAndSaysWhy() async {
        let (offline, _) = stub { _ in (StubURLProtocol.offline, Data()) }
        let store = OpenPastSession()
        store.opened(open)
        await store.finish(using: offline)
        #expect(store.session == open && store.error == "Could not finish logging. Check your connection and try again.")
        let (refused, _) = stub { _ in (400, Self.refusal) }
        await store.finish(using: refused)
        #expect(store.session == open && store.error == Self.sentence)
    }

    @Test func anAnswerForTheInstanceBeforeIsDropped() async {
        let hold = DispatchSemaphore(value: 0)
        let (service, base) = stub { _ in
            hold.wait()
            return (200, Self.sessionData(opened: true))
        }
        let store = OpenPastSession()
        let read = Task { await store.refresh(using: service) }
        while StubURLProtocol.recorded(for: base).isEmpty {
            try? await Task.sleep(for: .milliseconds(10))
        }
        store.clear()
        hold.signal()
        await read.value
        #expect(store.session == nil)
    }

    // MARK: Refused starts

    @Test func aWallStartRefusedWith409ShowsTheSentence() async {
        let (service, _) = stub { _ in (409, Self.refusal) }
        await #expect(throws: APIError.rejected(message: Self.sentence)) {
            _ = try await service.startSession(wallId: UUID(), clientRequestId: UUID())
        }
        let (gone, _) = stub { _ in (409, Data()) }
        await #expect(throws: APIError.status(409)) {
            _ = try await gone.startSession(wallId: UUID())
        }
    }

    @Test func aStartWithoutAGymOrAWallIsRefusedWithTheSentence() async {
        let (service, _) = stub { _ in (400, Self.refusal) }
        await #expect(throws: APIError.rejected(message: Self.sentence)) {
            _ = try await service.startGradeSession(clientRequestId: UUID())
        }
        #expect(ActivityViewModel.startMessage(for: APIError.rejected(message: Self.sentence)) == Self.sentence)
        #expect(ActivityViewModel.startMessage(for: URLError(.notConnectedToInternet)) ==
            "Could not start the session. Check your connection and try again.")
    }

    // MARK: "Start a session now?"

    /// Starts in the gym are refused until `finish-logging` was called.
    private func gymModel(logging: Bool = true) -> (GymSessionModel, URL) {
        let finished = CallCount()
        let started = Data(#"{"id":"\#(UUID())","wallId":null,"startedAt":"2026-12-27T09:00:00+00:00","endedAt":null,"gymId":"\#(Self.gym)"}"#.utf8)
        let (service, base) = stub { request in
            switch request.url?.path() ?? "" {
            case ActivityPaths.gymSessions(Self.gym):
                return finished.value == 0 ? (400, Self.refusal) : (200, started)
            case ActivityPaths.loggingSession:
                return logging && finished.value == 0 ? (200, Self.sessionData(opened: true)) : (404, Data())
            case ActivityPaths.finishLogging(UUID(uuidString: Self.id)!):
                finished.next()
                return (200, Self.sessionData(opened: false))
            default:
                return (404, Data())
            }
        }
        return (GymSessionModel(gymId: Self.gym, service: service), base)
    }

    @Test func aRefusedStartWhileLoggingAsksBeforeFinishingAnything() async {
        let (model, base) = gymModel()
        _ = await model.read()
        let started = await model.start()
        #expect(started == nil && model.error == nil)
        #expect(model.blocking?.id == UUID(uuidString: Self.id))
        #expect(!paths(base).contains { $0.hasSuffix("finish-logging") }, "nothing is finished by itself")
        model.keepLogging()
        #expect(model.blocking == nil && model.error == nil)
    }

    @Test func finishAndStartFinishesThenStarts() async {
        let (model, base) = gymModel()
        _ = await model.read()
        _ = await model.start()
        let started = await model.finishAndStart()
        #expect(started?.gymId == Self.gym && model.blocking == nil && model.error == nil)
        let posts = StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "POST" }.map { $0.url?.path() ?? "" }
        let start = ActivityPaths.gymSessions(Self.gym)
        #expect(posts == [start, ActivityPaths.finishLogging(UUID(uuidString: Self.id)!), start])
    }

    @Test func aRefusalThatIsNotAboutALoggingSessionShowsTheSentence() async {
        let (model, _) = gymModel(logging: false)
        _ = await model.read()
        _ = await model.start()
        #expect(model.blocking == nil && model.error == Self.sentence)
    }
}

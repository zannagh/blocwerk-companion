import Foundation
import Testing
@testable import Blocwerk

/// Climbs by grade in the queue: its file, the gym's list and the connection pill's words.
@MainActor
struct GradeQueueTests {
    private static let gym = UUID()

    private func file() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "queue-\(UUID().uuidString).json")
    }

    private func climb(_ grade: String, gym: UUID? = GradeQueueTests.gym, at: Date = .now) -> QueuedMark {
        .climb(GradeClimbRequest(grade: grade, type: .send), gymId: gym, at: at)
    }

    /// A queue that keeps what it is given: its writer stops at the first write.
    private func waitingQueue() -> MarkQueue {
        MarkQueue(writer: ScriptedMarkWriter(Array(repeating: .signedOut, count: 20)), file: file())
    }

    private func page(
        _ queue: MarkQueue, list: [UUID] = []
    ) -> (GymPageModel, URL) {
        let ascents = list.map {
            #"{"id":"\#(UUID())","grade":"6B","type":"Send","loggedAt":"2026-12-24T10:00:00+00:00","clientRequestId":"\#($0)"}"#
        }.joined(separator: ",")
        let (session, base) = StubURLProtocol.session { request in
            request.httpMethod == "DELETE" ? (204, Data()) : (200, Data(#"{"ascents":[\#(ascents)],"nextPage":null}"#.utf8))
        }
        let client = APIClient(baseURL: base, session: session)
        let model = GymPageModel(
            gymId: Self.gym, service: APIGymService(client: client), log: APIActivityService(client: client), queue: queue)
        return (model, base)
    }

    @Test func aQueueFileFromBeforeStillLoads() throws {
        let url = file()
        let json = """
        {"entries":[{"id":"00000000-0000-0000-0000-000000000001","wallId":"00000000-0000-0000-0000-000000000002",
        "boulderId":"00000000-0000-0000-0000-000000000003","createdAt":800000000,"ownerTag":"a",
        "action":{"logAttempt":{"type":"Send","requestId":"00000000-0000-0000-0000-000000000004","at":800000000}}},
        {"id":"00000000-0000-0000-0000-000000000005","wallId":"00000000-0000-0000-0000-000000000002",
        "boulderId":"00000000-0000-0000-0000-000000000003","createdAt":800000000,"action":{"setFavorite":{"_0":true}}}],
        "ratings":[],"refusals":[]}
        """
        try Data(json.utf8).write(to: url)
        let entries = MarkQueueFile.load(from: url).entries
        let request = try #require(UUID(uuidString: "00000000-0000-0000-0000-000000000004"))
        #expect(entries.map(\.action) == [
            .logAttempt(type: .send, requestId: request, at: Date(timeIntervalSinceReferenceDate: 800_000_000)),
            .setFavorite(true),
        ])
    }

    @Test func aClimbByGradeIsReadBackFromTheFile() {
        let url = file()
        let marks = [climb("6B"), climb("7A", gym: nil)]
        MarkQueueFile(entries: marks).save(to: url)
        #expect(MarkQueueFile.load(from: url).entries == marks)
    }

    @Test func theGymsPageShowsItsWaitingClimbsNewestFirstAndDeletesOne() async {
        let queue = waitingQueue()
        queue.add(climb("6A", at: .now.addingTimeInterval(-60)))
        queue.add(climb("6B"))
        queue.add(climb("7A", gym: UUID()))
        queue.add(climb("7B", gym: nil))
        await queue.settle()
        let (model, _) = page(queue)
        #expect(model.queuedClimbs.map(\.grade) == ["6B", "6A"])
        let allWait = model.queuedClimbs.allSatisfy(\.isWaiting)
        #expect(allWait)
        model.takeBack(model.queuedClimbs[0])
        #expect(model.queuedClimbs.map(\.grade) == ["6A"] && queue.entries.count == 3 && model.climbsError == nil)
    }

    /// A try's answer was lost: after the × the instance's own climb stands in the list.
    @Test func aClimbTakenBackThatTheInstanceHasShowsInTheList() async throws {
        let queue = waitingQueue()
        let waiting = climb("6B")
        queue.add(waiting)
        await queue.settle()
        let (model, _) = page(queue, list: [waiting.boulderId])
        #expect(model.takeBack(try #require(model.queuedClimbs.first)))
        #expect(model.queuedClimbs.isEmpty && model.climbs == nil)
        await model.readClimbs(quietly: true)
        #expect(model.climbs?.map(\.clientRequestId) == [waiting.boulderId])
    }

    @Test func aQuietReadWithoutSignalSaysNothing() async {
        let (session, base) = StubURLProtocol.session { _ in (StubURLProtocol.offline, Data()) }
        let client = APIClient(baseURL: base, session: session)
        let model = GymPageModel(gymId: Self.gym, service: APIGymService(client: client), log: APIActivityService(client: client))
        await model.readClimbs(quietly: true)
        #expect(model.climbsError == nil)
        await model.readClimbs()
        #expect(model.climbsError != nil)
    }

    @Test func aSentClimbStaysUntilTheListIsReadAgain() async {
        let queue = MarkQueue(writer: ScriptedMarkWriter([]), file: file())
        queue.add(climb("6B"))
        await queue.settle()
        let (model, _) = page(queue)
        #expect(model.queuedClimbs.map(\.grade) == ["6B"] && model.queuedClimbs.first?.isWaiting == false)
        await model.readClimbs()
        #expect(model.queuedClimbs.isEmpty)
    }

    @Test func aClimbTheListHasAlreadyIsNotShownTwiceAndItsDeleteTakesItOutOfTheQueue() async throws {
        let queue = waitingQueue()
        let waiting = climb("6B")
        queue.add(waiting)
        await queue.settle()
        let (model, _) = page(queue, list: [waiting.boulderId])
        await model.readClimbs()
        #expect(model.queuedClimbs.isEmpty && queue.entries.count == 1)
        await model.delete(try #require(model.climbs?.first))
        #expect(queue.entries.isEmpty)
    }

    @Test func thePillCountsAWaitingClimbAndNamesARefusedOne() async {
        let waiting = waitingQueue()
        waiting.add(climb("6B"))
        await waiting.settle()
        func read(_ queue: MarkQueue) -> SyncSnapshot {
            SyncSources.read(instance: nil, isSignedIn: true, isOnline: false, queue: queue, jobs: [])
        }
        #expect(read(waiting).pending == 1)
        #expect(MarkKindWords(climb("6B").action) == MarkKindWords(climb("7A").action))
        #expect(MarkKindWords(climb("6B").action).many == "climbs by grade")
        let refused = MarkQueue(writer: ScriptedMarkWriter([.permanent("No.")]), file: file())
        refused.add(climb("6B"))
        await refused.settle()
        let pill = SyncPillState.make(snapshot: read(refused), bubble: nil)
        #expect(pill?.errors == ["6B (V4-) · Send: No."])
    }

    @Test(arguments: [
        (403, "You can't log this climb here."), (404, "The gym or session of this climb is not there any more."),
        (400, "The instance refused this climb."),
    ])
    func aRefusalLaterSpeaksOfAClimb(status: Int, words: String) async {
        let (session, base) = StubURLProtocol.session { _ in (status, Data()) }
        let writer = HTTPMarkWriter(client: APIClient(baseURL: base, session: session))
        #expect(await writer.send(climb("6B")) == .permanent(words))
    }
}

import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The grade pad without signal: which climbs are kept in the queue, which are not, and taking one back.
@MainActor
struct GradeLogOfflineTests {
    private nonisolated static let climb = Data(#"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000c001","grade":"6B","type":"Send"}"#.utf8)
    private static let tapped = Date(timeIntervalSince1970: 1_798_200_000)
    private let defaults = UserDefaults(suiteName: "GradeLogOfflineTests-\(UUID().uuidString)")!

    private struct Pad {
        let model: GradeLogModel
        let queue: MarkQueue
        let base: URL
    }

    private func makePad(
        gymId: UUID? = nil, sessionId: UUID? = nil, writer: (any MarkWriter)? = ScriptedMarkWriter([.signedOut]),
        limit: Duration = .seconds(8), _ answers: @escaping @Sendable (URLRequest) -> (Int, Data)
    ) -> Pad {
        let (session, base) = StubURLProtocol.session(answers)
        let client = APIClient(baseURL: base, session: session)
        let file = FileManager.default.temporaryDirectory.appending(path: "queue-\(UUID().uuidString).json")
        let queue = MarkQueue(writer: writer ?? HTTPMarkWriter(client: client), file: file)
        let model = GradeLogModel(
            service: APIActivityService(client: client), gymId: gymId, sessionId: sessionId, defaults: defaults,
            queue: queue, answerLimit: limit, now: { Self.tapped })
        return Pad(model: model, queue: queue, base: base)
    }

    private func tap(_ pad: Pad) async {
        pad.model.pick("6B")
        await pad.model.log(.send)
    }

    private func bodies(_ base: URL) throws -> [[String: String]] {
        try StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "POST" }
            .map { try JSONDecoder().decode([String: String].self, from: $0.httpBody ?? Data()) }
    }

    private func sentKey(_ pad: Pad) throws -> UUID {
        try #require(try bodies(pad.base).first?["clientRequestId"].flatMap(UUID.init(uuidString:)))
    }

    @Test(arguments: [nil, UUID()]) func aClimbWithoutSignalIsKeptAndTakenBack(gym: UUID?) async throws {
        let pad = makePad(gymId: gym) { _ in (StubURLProtocol.offline, Data()) }
        await tap(pad)
        let kept = try #require(pad.queue.entries.first)
        let key = try sentKey(pad)
        #expect(kept.action == .logGrade(grade: "6B", type: .send, gymId: gym, sessionId: nil, requestId: key, at: Self.tapped))
        #expect(kept.wallId == gym ?? QueuedMark.noGym && kept.boulderId == key)
        let request = MarkRequest(kept)
        #expect(request.method == "POST" && request.path == ActivityPaths.climbs(gymId: gym))
        #expect(request.body == [
            "grade": .string("6B"), "type": .string("Send"), "clientRequestId": .string(WallPaths.id(key)),
            "loggedAt": .string(Self.tapped.formatted(.iso8601)),
        ])
        #expect(pad.model.choice.grade == nil && pad.model.error == nil && pad.model.last == nil && !pad.model.isBusy)
        #expect(pad.model.said == "Kept on this iPhone: 6B · Send. It is sent when there is a connection.")
        #expect(pad.model.climbs.map(\.grade) == ["6B"])
        await pad.model.undo()
        #expect(pad.queue.entries.isEmpty && pad.model.said == nil && pad.model.climbs.isEmpty && pad.model.error == nil)
    }

    @Test func noAnswerInTimeKeepsTheClimbUnderTheSameKey() async throws {
        let pad = makePad(limit: .milliseconds(50)) { _ in (StubURLProtocol.noAnswer, Data()) }
        await tap(pad)
        let key = try sentKey(pad)
        #expect(pad.queue.entries.map(\.boulderId) == [key])
        #expect(pad.model.choice.grade == nil && pad.model.error == nil)
    }

    /// The first try may be logged: Undo must not look as if the climb were gone.
    @Test(arguments: [StubURLProtocol.noAnswer, 502, 200]) func aClimbThatMayHaveArrivedIsNotCalledGoneByUndo(status: Int) async {
        let pad = makePad(limit: .milliseconds(500)) { _ in (status, Data("?".utf8)) }
        await tap(pad)
        #expect(pad.queue.entries.count == 1 && pad.model.error == nil)
        await pad.model.undo()
        #expect(pad.queue.entries.isEmpty && pad.model.climbs.isEmpty && pad.model.said == nil)
        #expect(pad.model.error == "6B · Send is not sent any more. The first try got no answer, so it may be logged already: "
            + "please look at your climbs.")
        // The next climb's Undo speaks of that climb alone.
        await tap(pad)
        #expect(pad.model.error == nil)
    }

    @Test(arguments: [502, 429, 200]) func anUnusableAnswerIsSentAgainUnderTheSameKey(status: Int) async throws {
        let tries = Mutex(0)
        let pad = makePad(writer: nil) { _ in
            let first = tries.withLock { count in
                count += 1
                return count == 1
            }
            return first ? (status, Data("?".utf8)) : (200, Self.climb)
        }
        await tap(pad)
        await pad.queue.settle()
        #expect(pad.queue.entries.isEmpty && pad.queue.refusals.isEmpty)
        let keys = try bodies(pad.base).compactMap { $0["clientRequestId"]?.lowercased() }
        #expect(keys.count == 2 && Set(keys).count == 1)
    }

    @Test(arguments: [400, 401, 403, 404]) func aRefusedClimbIsNotKept(status: Int) async {
        let pad = makePad { _ in (status, Data()) }
        await tap(pad)
        #expect(pad.queue.entries.isEmpty && pad.model.said == nil)
        #expect(pad.model.choice.grade == "6B" && pad.model.error?.contains("was not saved") == true)
    }

    @Test func aRefusalInTheInstancesWordsIsNotKept() async {
        let pad = makePad { _ in (400, Data(#"{"message":"No."}"#.utf8)) }
        await tap(pad)
        #expect(pad.queue.entries.isEmpty && pad.model.error == "6B · Send was not saved. No.")
    }

    @Test func aPastSessionsClimbCarriesTheSessionAndNoTime() async throws {
        let session = UUID()
        let pad = makePad(sessionId: session) { _ in (StubURLProtocol.offline, Data()) }
        await tap(pad)
        let body = try #require(pad.queue.entries.first.map(MarkRequest.init)?.body)
        #expect(body["sessionId"] == .string(WallPaths.id(session)) && body["loggedAt"] == nil)
    }

    @Test func aClimbBeingSentCannotBeTakenBack() async throws {
        let writer = HeldMarkWriter()
        let pad = makePad(writer: writer) { _ in (StubURLProtocol.offline, Data()) }
        await tap(pad)
        // Bounded: a climb that never reaches the writer must fail the test, not hang it.
        for _ in 0..<500 where await !writer.isHolding {
            try await Task.sleep(for: .milliseconds(10))
        }
        try #require(await writer.isHolding)
        await pad.model.undo()
        #expect(pad.queue.entries.count == 1 && pad.model.climbs.count == 1)
        #expect(pad.model.error == "6B · Send is being sent or has been sent already, so it was not taken back.")
        await writer.letGo()
    }

    @Test func aClimbSentAlreadyCannotBeTakenBack() async {
        let pad = makePad(writer: ScriptedMarkWriter([])) { _ in (StubURLProtocol.offline, Data()) }
        await tap(pad)
        await pad.queue.settle()
        #expect(pad.model.said == "Logged 6B · Send" && !pad.model.canUndo)
        await pad.model.undo()
        #expect(pad.model.climbs.count == 1 && pad.model.said == nil)
        #expect(pad.model.error?.hasSuffix("so it was not taken back.") == true)
    }

    @Test func aKeptClimbRefusedLaterIsNotCalledLogged() async {
        let pad = makePad(writer: ScriptedMarkWriter([.permanent("No.")])) { _ in (StubURLProtocol.offline, Data()) }
        await tap(pad)
        #expect(pad.model.canUndo)
        await pad.queue.settle()
        #expect(pad.queue.refusals.count == 1 && pad.model.said == nil && !pad.model.canUndo)
    }

    @Test func aSavedClimbReplacesTheKeptOne() async {
        let tries = Mutex(0)
        let pad = makePad { _ in
            tries.withLock { count in
                count += 1
                return count == 1 ? (StubURLProtocol.offline, Data()) : (200, Self.climb)
            }
        }
        await tap(pad)
        await tap(pad)
        #expect(pad.model.kept == nil && pad.model.said == "Logged 6B · Send" && pad.model.climbs.count == 2)
    }
}

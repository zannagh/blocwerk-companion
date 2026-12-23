import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The session a climb in a gym needs: found, started, or started in place of the one that was shown.
@MainActor
struct GymSessionTests {
    private nonisolated static let gym = "6b1b0c2e-1111-4a6f-9c11-00000000a001"
    private nonisolated static let onWall = session("6b1b0c2e-1111-4a6f-9c11-00000000d001", wall: "6b1b0c2e-1111-4a6f-9c11-00000000b001")
    private nonisolated static let here = session("6b1b0c2e-1111-4a6f-9c11-00000000d002", gym: gym)

    private nonisolated static func session(_ id: String, wall: String? = nil, gym: String? = nil) -> Data {
        func text(_ value: String?) -> String { value.map { "\"\($0)\"" } ?? "null" }
        return Data(#"{"id":"\#(id)","wallId":\#(text(wall)),"wallName":"Cave","startedAt":"2026-12-23T09:00:00+00:00","endedAt":null,"gymId":\#(text(gym)),"gymName":"Boulder Gym"}"#.utf8)
    }

    /// `active` answers which session is open, `start` the start.
    private func model(
        active: @escaping @Sendable () -> Data?, start: @escaping @Sendable () -> (Int, Data) = { (200, Self.here) }
    ) throws -> (GymSessionModel, URL) {
        let (session, base) = StubURLProtocol.session { request in
            if request.httpMethod == "POST" {
                return start()
            }
            return active().map { (200, $0) } ?? (404, Data())
        }
        let service = APIActivityService(client: APIClient(baseURL: base, session: session))
        return (GymSessionModel(gymId: try #require(UUID(uuidString: Self.gym)), service: service), base)
    }

    private func starts(_ base: URL) throws -> [StartGradeSessionRequest] {
        try StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "POST" }.map {
            #expect($0.url?.path() == "/api/v1/gyms/\(Self.gym)/sessions")
            return try JSONDecoder().decode(StartGradeSessionRequest.self, from: $0.httpBody ?? Data())
        }
    }

    @Test func withNoneOpenOneIsStartedInTheGym() async throws {
        let (model, base) = try model(active: { nil })
        #expect(await model.start() == nil, "nothing was read yet")
        #expect(await model.read() == nil)
        #expect(model.hasRead && model.elsewhere == nil)
        #expect(await model.start()?.gymId?.uuidString.lowercased() == Self.gym)
        #expect(try starts(base).count == 1 && model.takeEnded() == nil)
    }

    @Test func oneOpenHereNeedsNoStart() async throws {
        let (model, base) = try model(active: { Self.here })
        #expect(await model.read()?.gymName == "Boulder Gym")
        #expect(try starts(base).isEmpty)
    }

    @Test func theOneThatWasShownIsEndedAndHealthHearsOfItOnce() async throws {
        let (model, _) = try model(active: { Self.onWall })
        #expect(await model.read() == nil)
        #expect(model.elsewhere?.wallName == "Cave")
        #expect(await model.start() != nil)
        #expect(model.takeEnded()?.start == model.elsewhere?.startedAt)
        #expect(model.takeEnded() == nil)
    }

    @Test func aSessionNobodyWasShownIsNotEnded() async throws {
        let isOnWall = Mutex(false)
        let (model, base) = try model(active: { isOnWall.withLock { $0 } ? Self.onWall : nil })
        _ = await model.read()
        isOnWall.withLock { $0 = true }
        #expect(await model.start() == nil)
        #expect(try starts(base).isEmpty && model.error == ActivityViewModel.sessionChanged)
        #expect(model.elsewhere != nil, "now it is shown")
        #expect(await model.start() != nil)
    }

    @Test func aStartWhoseAnswerWasLostIsFoundAndStillEndedTheOther() async throws {
        let isHere = Mutex(false)
        let (model, base) = try model(active: { isHere.withLock { $0 } ? Self.here : Self.onWall }, start: { (502, Data()) })
        _ = await model.read()
        #expect(await model.start() == nil)
        #expect(model.error != nil && model.takeEnded() == nil, "nobody knows yet")
        isHere.withLock { $0 = true }
        #expect(await model.start() != nil)
        #expect(try starts(base).count == 1 && model.takeEnded() != nil)
    }

    @Test func aSecondTryKeepsItsKey() async throws {
        let isDown = Mutex(true)
        let (model, base) = try model(active: { nil }, start: { isDown.withLock { $0 } ? (503, Data()) : (200, Self.here) })
        _ = await model.read()
        _ = await model.start()
        isDown.withLock { $0 = false }
        #expect(await model.start() != nil)
        let sent = try starts(base)
        #expect(sent.count == 2 && sent[0] == sent[1])
    }

    @Test func anInstanceThatCannotBeAskedStartsNothing() async throws {
        let (model, base) = try model(active: { Data("no session".utf8) })
        #expect(await model.read() == nil)
        #expect(!model.hasRead && model.error != nil)
        #expect(await model.start() == nil)
        #expect(try starts(base).isEmpty)
    }

    @Test func aPastSessionAndItsClimbsAreInTheGym() async throws {
        let answer = Data(#"{"session":\#(String(decoding: Self.here, as: UTF8.self)),"activity":null}"#.utf8)
        let climb = Data(#"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000c001","grade":"6B","type":"Send"}"#.utf8)
        let (session, base) = StubURLProtocol.session { $0.url?.path().hasSuffix("/past") == true ? (200, answer) : (200, climb) }
        let service = APIActivityService(client: APIClient(baseURL: base, session: session))
        let model = PastSessionModel(service: service, gymId: UUID(uuidString: Self.gym), pick: "6B")
        await model.add()
        let pad = try #require(model.pad)
        #expect(pad.choice.label == "6B")
        await pad.log(.send)
        let sent = StubURLProtocol.recorded(for: base)
        #expect(sent.map { $0.url?.path() } == ["/api/v1/me/sessions/past", "/api/v1/gyms/\(Self.gym)/ascents"])
        let past = try JSONDecoder().decode(PastSessionRequest.self, from: sent[0].httpBody ?? Data())
        #expect(past.gymId?.uuidString.lowercased() == Self.gym)
    }
}

import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// "Start session": the walls and the gyms somebody climbs in, and a start in one of those.
@MainActor
struct StartSessionTests {
    private nonisolated static let gymA = "6b1b0c2e-1111-4a6f-9c11-00000000a001"
    private nonisolated static let gymB = "6b1b0c2e-1111-4a6f-9c11-00000000a002"
    private nonisolated static let listed = #"{"gyms":[{"id":"\#(gymA)","name":"Boulder Gym","kind":"Gym","address":"Munich","isHidden":false,"isOwner":false,"myRole":null}]}"#
    private nonisolated static let here = session(ended: "null")
    private nonisolated static let over = session(ended: "\"2026-12-23T10:00:00+00:00\"")

    private nonisolated static func session(ended: String) -> Data {
        Data(#"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000d002","wallId":null,"gymId":"\#(gymA)","gymName":"Boulder Gym","startedAt":"2026-12-23T09:00:00+00:00","endedAt":\#(ended)}"#.utf8)
    }

    private func gym(_ id: String) throws -> Gym {
        Gym(id: try #require(UUID(uuidString: id)), name: "Boulder Gym", address: "Munich")
    }

    private func gyms(_ status: Int, _ text: String = "") -> (APIGymService, URL) {
        let (session, base) = StubURLProtocol.session { _ in (status, Data(text.utf8)) }
        return (APIGymService(client: APIClient(baseURL: base, session: session)), base)
    }

    /// `start` answers a start; `open` is the session that runs.
    private func activity(
        open: Data? = nil, start: @escaping @Sendable () -> (Int, Data) = { (200, Self.here) }
    ) -> (ActivityViewModel, URL) {
        let (session, base) = StubURLProtocol.session { request in
            if request.httpMethod == "POST" {
                return start()
            }
            return open.map { (200, $0) } ?? (404, Data())
        }
        return (ActivityViewModel(service: APIActivityService(client: APIClient(baseURL: base, session: session))), base)
    }

    private func starts(_ base: URL) throws -> [(path: String, key: UUID)] {
        try StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "POST" }.map {
            let body = try JSONDecoder().decode(StartGradeSessionRequest.self, from: $0.httpBody ?? Data())
            return ($0.url?.path() ?? "", body.clientRequestId)
        }
    }

    private func freshDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "start-session-\(UUID().uuidString)"))
    }

    @Test func theGymsClimbedInAreReadWithTheLimit() async throws {
        let (service, base) = gyms(200, Self.listed)
        let found = try #require(try await service.climbedIn(limit: 5))
        #expect(found.map(\.name) == ["Boulder Gym"])
        let url = try #require(StubURLProtocol.recorded(for: base).first?.url)
        #expect(url.path() == "/api/v1/gyms/climbed-in" && url.query() == "limit=5")
    }

    @Test func anInstanceWithoutTheRouteAnswersNil() async throws {
        let (service, _) = gyms(404)
        #expect(try await service.climbedIn(limit: 5) == nil)
    }

    @Test func theSheetShowsWallsAndGyms() async throws {
        let (service, _) = gyms(200, Self.listed)
        let model = StartSessionModel(defaults: try freshDefaults())
        await model.load(from: ActivityViewModel(service: FixtureActivityService()), gyms: service)
        #expect(model.walls?.count == 1 && model.gyms.count == 1 && model.offersGyms == true)
    }

    @Test func theGymsWaitForTheWallsButNotForTheirRetry() async throws {
        let isDown = Mutex(true)
        let (session, base) = StubURLProtocol.session { _ in isDown.withLock { $0 } ? (500, Data()) : (200, Data("[]".utf8)) }
        let activity = ActivityViewModel(service: APIActivityService(client: APIClient(baseURL: base, session: session)))
        let model = StartSessionModel(defaults: try freshDefaults())
        #expect(!model.hasAskedForWalls)
        await model.loadWalls(from: activity)
        #expect(model.hasAskedForWalls && model.wallsError != nil)
        isDown.withLock { $0 = false }
        await model.loadWalls(from: activity)
        #expect(model.hasAskedForWalls && model.wallsError == nil && model.walls?.isEmpty == true)
    }

    @Test func theWallsCanBePickedWhenTheGymsFail() async throws {
        let (service, _) = gyms(500)
        let model = StartSessionModel(defaults: try freshDefaults())
        await model.load(from: ActivityViewModel(service: FixtureActivityService()), gyms: service)
        #expect(model.walls?.count == 1 && model.wallsError == nil)
        #expect(model.gyms.isEmpty && model.offersGyms == false)
    }

    @Test func anOlderInstanceKnownToHaveGymsStillLeadsToThem() async throws {
        let (session, base) = StubURLProtocol.session { request in
            request.url?.path().hasSuffix("/climbed-in") == true ? (404, Data()) : (200, Data(#"{"gyms":[],"nextPage":null}"#.utf8))
        }
        let service = APIGymService(client: APIClient(baseURL: base, session: session))
        let defaults = try freshDefaults()
        await GymListModel(defaults: defaults).load(from: service)
        let model = StartSessionModel(defaults: defaults)
        await model.load(from: ActivityViewModel(service: FixtureActivityService()), gyms: service)
        #expect(model.gyms.isEmpty && model.offersGyms == true)
    }

    @Test func aStartGoesToTheGymWithAKey() async throws {
        let (model, base) = activity()
        let first = try gym(Self.gymA)
        #expect(await model.startSession(in: first))
        #expect(try starts(base).map(\.path) == ["/api/v1/gyms/\(Self.gymA)/sessions"])
        #expect(model.gymStartRequestIds.isEmpty, "answered: the next start has a new key")
    }

    @Test func aLostAnswerKeepsTheKeyForThatGymOnly() async throws {
        let isDown = Mutex(true)
        let (model, base) = activity(start: { isDown.withLock { $0 } ? (502, Data()) : (200, Self.here) })
        let (first, second) = (try gym(Self.gymA), try gym(Self.gymB))
        #expect(await model.startSession(in: first) == false)
        #expect(model.notice != nil)
        #expect(await model.startSession(in: second) == false)
        isDown.withLock { $0 = false }
        #expect(await model.startSession(in: first))
        let keys = try starts(base).map(\.key)
        #expect(keys.count == 3 && keys[0] != keys[1] && keys[0] == keys[2])
        #expect(keys[0] != model.startRequestId, "nor is it a wall's")
    }

    @Test func aKeyAnsweredWithASessionThatIsOverStartsANewOne() async throws {
        let answers = Mutex([(200, Self.over), (200, Self.here)])
        let (model, base) = activity(start: { answers.withLock { $0.removeFirst() } })
        let first = try gym(Self.gymA)
        #expect(await model.startSession(in: first))
        let keys = try starts(base).map(\.key)
        #expect(keys.count == 2 && keys[0] != keys[1])
    }

    @Test func nothingStartsInAGymWhileASessionRuns() async throws {
        let (model, base) = activity(open: Self.here)
        model.gymStartRequestIds = [try gym(Self.gymB).id: UUID()]
        let first = try gym(Self.gymA)
        #expect(await model.startSession(in: first) == false)
        #expect(try starts(base).isEmpty && model.notice == ActivityViewModel.alreadyRunning)
        #expect(model.gymStartRequestIds.isEmpty)
    }
}

import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// One gym's page: what it reads, a gym that is not there, and deleting a climb.
@MainActor
struct GymPageTests {
    private nonisolated static let gym = "6b1b0c2e-1111-4a6f-9c11-00000000a001"

    private nonisolated static func climbs(_ count: Int) -> String {
        let rows = (0..<count).map {
            #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000c00\#($0)","gymId":"\#(gym)","grade":"6B","type":"Send","loggedAt":"2026-12-23T07:30:00+00:00","clientRequestId":null,"activityId":null,"withoutGym":false}"#
        }
        return #"{"ascents":[\#(rows.joined(separator: ","))],"nextPage":null}"#
    }

    private func model(_ answers: @escaping @Sendable (URLRequest) -> (Int, String)) throws -> (GymPageModel, URL) {
        let (session, base) = StubURLProtocol.session { request in
            let (status, text) = answers(request)
            return (status, Data(text.utf8))
        }
        let client = APIClient(baseURL: base, session: session)
        let id = try #require(UUID(uuidString: Self.gym))
        return (GymPageModel(gymId: id, service: APIGymService(client: client), log: APIActivityService(client: client)), base)
    }

    private nonisolated static func answer(_ request: URLRequest) -> (Int, String) {
        let path = request.url?.path() ?? ""
        if request.httpMethod == "DELETE" {
            return (204, "")
        }
        if path.hasSuffix("/walls") {
            return (200, #"[{"id":"6b1b0c2e-1111-4a6f-9c11-00000000b001","name":"Spray wall","photoSha256":null}]"#)
        }
        if path.hasSuffix("/ascents") {
            return (200, climbs(7))
        }
        return (200, #"{"id":"\#(gym)","name":"Boulder Gym","kind":"Gym","address":"Munich","isHidden":false,"isOwner":false,"myRole":null}"#)
    }

    @Test func itReadsTheGymItsWallsAndTheNewestClimbs() async throws {
        let (model, _) = try model(Self.answer)
        await model.load()
        #expect(model.gym?.name == "Boulder Gym" && model.walls.count == 1 && model.error == nil)
        #expect(model.shownClimbs.count == GymPageModel.firstShown && model.hasMoreClimbs)
        model.showsAll = true
        #expect(model.shownClimbs.count == 7 && !model.hasMoreClimbs)
    }

    @Test func aGymThatIsNotThereIsMissingNotFailed() async throws {
        let (model, _) = try model { _ in (404, "") }
        await model.load()
        #expect(model.isMissing && model.gym == nil && model.error == nil)
    }

    @Test func oneFailedReadLeavesTheRest() async throws {
        let (model, _) = try model { $0.url?.path().hasSuffix("/walls") == true ? (500, "") : Self.answer($0) }
        await model.load()
        #expect(model.gym != nil && model.climbs?.count == 7 && model.wallsError != nil && model.climbsError == nil)
    }

    @Test func aWallListThatCannotBeReadIsNotAnEmptyOne() async {
        #expect(await GymWallWay.ownWalls(from: RefusingWallSource(error: URLError(.timedOut))) == nil)
        #expect(await GymWallWay.ownWalls(from: nil) == [])
    }

    @Test func aClimbIsDeletedAlsoWhenItIsGoneAlready() async throws {
        let status = Mutex(404)
        let (model, base) = try model { $0.httpMethod == "DELETE" ? (status.withLock { $0 }, "") : Self.answer($0) }
        await model.load()
        let climbs = try #require(model.climbs)
        await model.delete(climbs[0])
        #expect(model.climbs?.count == 6 && model.climbsError == nil)
        status.withLock { $0 = 500 }
        await model.delete(climbs[1])
        #expect(model.climbs?.count == 6 && model.climbsError == "The climb was not deleted. Please try again.")
        let deleted = StubURLProtocol.recorded(for: base).first { $0.httpMethod == "DELETE" }?.url?.path()
        #expect(deleted == "/api/v1/gyms/\(Self.gym)/ascents/6b1b0c2e-1111-4a6f-9c11-00000000c000")
    }
}

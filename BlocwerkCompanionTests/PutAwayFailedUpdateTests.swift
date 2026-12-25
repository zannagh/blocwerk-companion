import Foundation
import Testing
@testable import Blocwerk

/// "Put away" ends the failed update it was shown for, and never another one.
struct PutAwayFailedUpdateTests {
    private let wall = UpdateReviewFixture.wallId
    private let failed = UpdateReviewFixture.runId
    private let newer = UUID()

    /// The requests made when this is the wall's current run.
    private func putAway(current: UUID?, status: Int, deleteStatus: Int = 204) async throws -> [URLRequest] {
        let (session, base) = StubURLProtocol.session { request in
            if request.httpMethod == "DELETE" {
                return (deleteStatus, Data())
            }
            guard let current else {
                return (404, Data())
            }
            return (200, Data(#"{"id":"\#(current.uuidString)","status":\#(status)}"#.utf8))
        }
        try await APIClient(baseURL: base, session: session).putAwayFailedUpdate(wall, runId: failed)
        return StubURLProtocol.recorded(for: base)
    }

    private func discarded(_ requests: [URLRequest]) -> [String] {
        requests.filter { $0.httpMethod == "DELETE" }.compactMap { $0.url?.path() }
    }

    @Test func theFailedUpdateIsDiscardedByItsId() async throws {
        let requests = try await putAway(current: failed, status: UpdateRunState.failed)
        #expect(discarded(requests) == ["/api/walls/\(WallPaths.id(wall))/refresh/\(WallPaths.id(failed))"])
    }

    /// Another admin began a new update after the card was shown: left alone at every stage, even when it failed too.
    @Test(arguments: 0...7)
    func aNewerUpdateIsLeftAlone(status: Int) async throws {
        let requests = try await putAway(current: newer, status: status)
        #expect(!requests.isEmpty)
        #expect(discarded(requests).isEmpty)
    }

    @Test func anUpdateThatIsNoLongerFailedIsLeftAlone() async throws {
        let requests = try await putAway(current: failed, status: UpdateRunState.readyToApply)
        #expect(discarded(requests).isEmpty)
    }

    /// A new update begun between the read and the discard: the instance refuses the old id, and nothing else is tried.
    @Test func aRefusedDiscardIsNoFailure() async throws {
        let requests = try await putAway(current: failed, status: UpdateRunState.failed, deleteStatus: 404)
        #expect(discarded(requests) == ["/api/walls/\(WallPaths.id(wall))/refresh/\(WallPaths.id(failed))"])
    }

    @Test func oneThatIsAlreadyGoneIsNoFailure() async throws {
        let requests = try await putAway(current: nil, status: 0)
        #expect(discarded(requests).isEmpty)
    }
}

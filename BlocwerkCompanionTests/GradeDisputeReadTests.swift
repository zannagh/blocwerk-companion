import Foundation
import Testing
@testable import Blocwerk

/// The list's read of the disputed grades: the answer, an instance without the route, and offline.
struct GradeDisputeReadTests {
    private let wall = UUID()
    private let answer = #"{"disputes":[{"boulderId":"745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e","lap":2,"grade":"7A"},"#
        + #"{"boulderId":"745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e","lap":1,"grade":null}]}"#

    private func source(_ store: ShaFileStore, _ handler: @escaping StubURLProtocol.Handler) -> (HTTPWallDataSource, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session)
        return (HTTPWallDataSource(client: client, store: store, scanStore: store), base)
    }

    private func store() -> ShaFileStore {
        ShaFileStore(folder: URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory))
    }

    @Test func theAnswerIsReadAndKept() async {
        let (store, answer) = (store(), self.answer)
        let (source, base) = source(store) { _ in (200, Data(answer.utf8)) }
        let disputes = await source.gradeDisputes(wall)
        #expect(disputes.map(\.lap) == [2, 1] && disputes.map(\.grade) == ["7A", nil])
        #expect(StubURLProtocol.recorded(for: base).first?.url?.path() == WallPaths.gradeDisputes(wall))
        #expect(store.data(for: "disputes-\(WallPaths.id(wall)).json") != nil)
        store.removeAll()
    }

    @Test(arguments: [("Guest", true), ("Member", false)])
    func aReadOnlyGuestIsKnownByTheRole(role: String, isGuest: Bool) async {
        let walls = #"[{"id":"\#(WallPaths.id(wall))","name":"W","memberCount":2,"hasPhoto":false,"#
            + #""role":"\#(role)","isOwner":false}]"#
        let (source, _) = source(store()) { request in
            request.url?.path() == WallPaths.meWalls ? (200, Data(walls.utf8)) : (404, Data())
        }
        #expect(await source.facts(wall).isGuest == isGuest)
        #expect(WallFacts.unknown.isGuest == nil)
    }

    @Test func anInstanceWithoutTheRouteIsAskedOnce() async {
        let store = store()
        let (source, base) = source(store) { _ in (404, Data()) }
        #expect(await source.gradeDisputes(wall).isEmpty)
        #expect(await source.gradeDisputes(wall).isEmpty)
        #expect(StubURLProtocol.recorded(for: base).count == 1)
    }

    @Test func anotherErrorShowsNoMarkAndIsNotRepeated() async {
        let store = store()
        let (source, base) = source(store) { _ in (500, Data()) }
        #expect(await source.gradeDisputes(wall).isEmpty)
        #expect(StubURLProtocol.recorded(for: base).count == 1)
    }
}

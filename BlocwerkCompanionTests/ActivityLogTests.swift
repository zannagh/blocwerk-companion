import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct ActivityLogTests {
    private func entry(_ type: String, details: String? = nil, subject: String? = nil) -> ActivityEntry {
        ActivityEntry(
            id: UUID(), type: type, userId: nil, userName: "Sam", avatarUrl: nil, boulderId: nil, details: details,
            timestamp: Date(), subjectUserId: nil, subjectUserName: subject)
    }

    @Test func rowsReadAsOnTheWeb() {
        #expect(ActivityText.chip("HoldMerged") == "Hold" && ActivityText.chip("BoulderCreated") == "New")
        #expect(ActivityText.chip("WallPhotoStaged") == "Photo" && ActivityText.chip("Unknown") == "Other")
        #expect(ActivityText.wallLine(entry("MemberRemoved", subject: "Max")) == "Sam removed Max")
        #expect(ActivityText.wallLine(entry("MemberRemoved")) == "Sam removed a member")
        #expect(ActivityText.wallLine(entry("SomethingNew")) == "Sam did something")
        #expect(ActivityText.boulderLine(entry("AttemptLogged", details: "Flash")) == "Sam flashed this")
        #expect(ActivityText.boulderLine(entry("AttemptLogged", details: nil)) == "Sam tried this")
        #expect(ActivityText.boulderLine(entry("CommentAdded")) == "Sam commented")
        #expect(ActivityText.chip("CommentRemoved") == "Comment" && ActivityText.chip("BetaVideoRemoved") == "Video")
        #expect(ActivityText.wallLine(entry("CommentRemoved")) == "Sam removed a comment")
        #expect(ActivityText.wallLine(entry("BetaVideoRemoved")) == "Sam removed a beta video")
        #expect(ActivityText.boulderLine(entry("BetaVideoRemoved")) == "Sam removed a beta video")
        #expect(ActivityText.tone("AttemptLogged") == .success && ActivityText.tone("HoldAdded") == nil)
    }

    @Test func pagesKnowWhetherAnOlderOneFollows() {
        #expect(ActivityLogPage(items: [], totalCount: 25, page: 0, pageSize: 20).hasOlder)
        #expect(!ActivityLogPage(items: [], totalCount: 25, page: 1, pageSize: 20).hasOlder)
        #expect(!ActivityLogPage(items: [], totalCount: 20, page: 0, pageSize: 20).hasOlder)
    }

    @Test func theLogsUseTheDeviceRoutes() async throws {
        let wall = WallFixtureIDs.wide
        let boulder = WallFixtureIDs.pinky
        let (session, base) = StubURLProtocol.session { _ in
            (200, Data(#"{"items":[{"id":"8a0d2b70-35a3-4a4f-9a4e-3a7f0d4f2c11","type":"MemberJoined","userId":null,"userName":"Ghost","avatarUrl":null,"boulderId":null,"details":null,"timestamp":"2026-11-28T10:00:00Z","subjectUserId":null,"subjectUserName":"Robin"}],"totalCount":1,"page":0,"pageSize":20}"#.utf8))
        }
        let logs = HTTPActivityLogService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session))
        let page = try await logs.wall(wall, page: 0, pageSize: 20)
        #expect(page.items.first?.subjectUserName == "Robin" && page.items.first?.userId == nil)
        _ = try await logs.boulder(wall, boulderId: boulder, page: 2, pageSize: 5)
        let urls = StubURLProtocol.recorded(for: base).compactMap(\.url)
        #expect(urls.map { $0.path() } == [
            "/api/v1/walls/\(WallPaths.id(wall))/activity",
            "/api/v1/walls/\(WallPaths.id(wall))/boulders/\(WallPaths.id(boulder))/activity",
        ])
        #expect(urls.map { $0.query() ?? "" } == ["page=0&pageSize=20", "page=2&pageSize=5"])
    }

    @Test func theModelPagesAndKeepsTheLastPageOnFailure() async throws {
        let model = ActivityLogModel(wallId: WallFixtureIDs.wide, pageSize: 2)
        let stub = StubActivityLogService(source: FixtureWallDataSource())
        await model.load(from: stub)
        #expect(model.current?.items.count == 2 && model.current?.hasOlder == true)
        await model.load(page: 1, from: stub)
        #expect(model.current?.page == 1)
        await model.load(page: 0, from: nil)
        #expect(model.current?.page == 1 && model.failure != nil)
    }
}

import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct View3DTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!

    @Test func asksTheRoutesWithTheKeyAndLoadsOnlyTheViewerURL() async throws {
        let (session, base) = StubURLProtocol.session { request in
            switch (request.httpMethod ?? "", request.url?.path() ?? "") {
            case ("GET", let path) where path.hasSuffix("/view3d"):
                return (200, Data(#"{"status":"Ok"}"#.utf8))
            case ("POST", let path) where path.hasSuffix("/view3d/session"):
                return (200, Data(#"{"url":"https://blocwerk.app/walls/x/3d?vt=abc","expiresAt":"2026-11-28T12:00:00Z"}"#.utf8))
            default:
                return (404, Data())
            }
        }
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session)
        let service = HTTPView3DService(client: client)
        #expect(try await service.status(wall) == .ok)
        let boulder = UUID()
        let viewer = try await service.session(wall, boulderId: boulder)
        let post = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(post.url?.path() == "/api/v1/walls/\(WallPaths.id(wall))/view3d/session")
        #expect(post.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_test")
        #expect(String(decoding: post.httpBody ?? Data(), as: UTF8.self) == #"{"boulderId":"\#(WallPaths.id(boulder))"}"#)
        #expect(viewer.expiresAt != nil)
        // The web view gets the viewer URL and no key.
        let request = View3DWebView.request(for: viewer)
        #expect(request.url == viewer.url && request.value(forHTTPHeaderField: "Authorization") == nil)
        #expect(request.url?.absoluteString.contains("bwk_") == false)
    }

    @Test func aRefusedViewerShowsTheInstancesWords() async throws {
        let (session, base) = StubURLProtocol.session { request in
            if request.url?.path().hasSuffix("/session") == true {
                return (429, Data(#"{"message":"You have 10 3D views open. Close one first."}"#.utf8))
            }
            return (404, Data())
        }
        let service = HTTPView3DService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session))
        let model = View3DModel(wallId: wall, boulderId: nil)
        await model.load(from: service)
        #expect(model.state == .failed("You have 10 3D views open. Close one first."))
        let post = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(post.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_test")
    }

    @Test func aWallWithoutAModelOffersNoView() throws {
        let decoded = try JSONDecoder().decode(View3DAvailability.self, from: Data(#"{"status":"SomethingNew"}"#.utf8))
        #expect(decoded.status == .noGeometry)
        #expect(View3DStatus.underMaintenance.message.hasPrefix("This wall is currently being updated"))
    }

    @Test func theWebViewStaysOnTheViewer() throws {
        let viewer = try #require(URL(string: "https://blocwerk.app/walls/\(WallPaths.id(wall))/3d?vt=abc"))
        let policy = View3DNavigationPolicy(viewer: viewer, wallId: wall)
        #expect(policy.allows(viewer))
        #expect(policy.allows(URL(string: "https://blocwerk.app/walls/\(WallPaths.id(wall))/3d?boulder=1")!))
        #expect(!policy.allows(URL(string: "https://blocwerk.app/walls/\(WallPaths.id(wall))")!))
        #expect(!policy.allows(URL(string: "https://blocwerk.app/walls/\(WallPaths.id(UUID()))/3d")!))
        #expect(!policy.allows(URL(string: "https://blocwerk.app/account/login")!))
        #expect(!policy.allows(URL(string: "https://evil.example/walls/\(WallPaths.id(wall))/3d")!))
        #expect(!policy.allows(URL(string: "http://blocwerk.app/walls/\(WallPaths.id(wall))/3d")!))
    }

    @Test func theModelExplainsAndKeepsAFreshURL() async throws {
        var now = Date(timeIntervalSince1970: 1_800_000_000)
        let model = View3DModel(wallId: wall, boulderId: nil, now: { now })
        await model.load(from: StubView3DService(status: .underMaintenance))
        #expect(model.state == .failed(View3DStatus.underMaintenance.message))
        await model.load(from: StubView3DService())
        guard case .ready(let first) = model.state else {
            Issue.record("expected a viewer URL")
            return
        }
        #expect(first.url.scheme == "data")
        now = now.addingTimeInterval(3600)
        await model.load(from: StubView3DService(status: .noGeometry))
        #expect(model.state == .ready(first))
        model.pageFailed("gone")
        #expect(model.state == .failed("gone"))
        #expect(View3DModel.message(for: APIError.status(404)).hasPrefix("This instance does not open the 3D view"))
    }

    @Test func expiredURLsAreAskedForAgain() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let url = URL(string: "https://blocwerk.app/x")!
        #expect(View3DSession(url: url, expiresAt: now.addingTimeInterval(60)).isFresh(at: now))
        #expect(!View3DSession(url: url, expiresAt: now.addingTimeInterval(2)).isFresh(at: now))
        #expect(View3DSession(url: url, expiresAt: nil).isFresh(at: now))
    }
}

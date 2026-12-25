import Foundation
import Synchronization
import Testing
import WebKit
@testable import Blocwerk

/// What a visitor of a public wall sees of its people, and the 3D view without an account.
@MainActor
struct VisitorPeopleTests {
    private let wall = UUID()
    private let boulder = UUID()

    private nonisolated static let wallJSON = """
        {"activity":[{"type":"AttemptLogged","on":"2026-12-24","name":"Brisk Heron","madeUp":true,"tick":"Flash",
        "boulder":"Slab","grade":"6B"},{"type":"BoulderCreated","on":"2026-12-03","name":"Jo","madeUp":false,"boulder":"Roof"}],
        "members":["Jo"],"view3D":"Ok"}
        """

    private func source(_ answer: @escaping @Sendable (String) -> (Int, Data)) -> (PublicWallDataSource, URL) {
        let (session, origin) = StubURLProtocol.session { answer($0.url?.path() ?? "") }
        return (PublicWallDataSource(wallId: wall, origin: origin, session: session), origin)
    }

    private func activity(_ type: String, tick: String? = nil, grade: String? = nil) -> VisitorActivity {
        VisitorActivity(
            type: type, on: CalendarDay(year: 2026, month: 12, day: 3), name: "Jo", madeUp: false, tick: tick, boulder: "Slab",
            grade: grade)
    }

    @Test func theWallsAnswerIsReadWithoutAnAccount() async throws {
        let (source, origin) = source { _ in (200, Data(Self.wallJSON.utf8)) }
        let found = try #require(await source.makeVisitor().wall())
        #expect(found.members == ["Jo"] && found.leaderboard == nil && found.view3D == .ok)
        #expect(found.activity.map { $0.line(onWall: true, usesFont: true) } == ["Brisk Heron flashed Slab (6B)", "Jo set Roof"])
        #expect(found.activity.map(\.chip) == ["Flash", "New"] && found.activity.map { VisitorNote.day($0.on) } == ["24 Dec 2026", "3 Dec 2026"])
        let request = try #require(StubURLProtocol.recorded(for: origin).first)
        #expect(request.url?.path() == "/api/walls/\(WallPaths.id(wall))/visitor" && request.url?.query() == nil)
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil && request.value(forHTTPHeaderField: "Cookie") == nil)
    }

    @Test func aRowSaysWhatHappenedInTheWebsitesWords() {
        let rows = [
            (activity("AttemptLogged", tick: "Send"), "Jo sent this boulder"),
            (activity("AttemptLogged", tick: "Attempt"), "Jo tried this boulder"),
            (activity("BoulderRevised"), "Jo revised this boulder"),
            (activity("CommentAdded"), "Jo commented on this boulder"),
            (activity("BetaVideoUploaded"), "Jo added a beta video to this boulder"),
        ]
        for (row, words) in rows {
            #expect(row.line(onWall: false, usesFont: true) == words)
        }
        #expect(activity("BoulderCreated", grade: "6B").line(onWall: true, usesFont: false)
            == "Jo set Slab (\(GradeScale.label("6B", usesFont: false)))")
    }

    @Test func aBouldersCommentsComeWithTheirText() async throws {
        let (source, origin) = source { _ in
            (200, Data(#"{"comments":[{"name":"Brisk Heron","madeUp":true,"text":"Heel!","on":"2026-12-24"}],"activity":[]}"#.utf8))
        }
        let found = try #require(await source.makeVisitor().people(on: boulder))
        #expect(found.comments.map(\.text) == ["Heel!"] && found.activity.isEmpty)
        #expect(StubURLProtocol.recorded(for: origin).first?.url?.path()
            == "/api/walls/\(WallPaths.id(wall))/boulders/\(WallPaths.id(boulder))/visitor")
    }

    /// The instance decides who is named, in the public document: the app asks nobody else who set a boulder.
    @Test func theSetterIsWhoThePublicDocumentNames() async {
        let (source, origin) = source { _ in (200, Data("[]".utf8)) }
        let meta = await BoulderMetas.refresh(wall, in: source)?[boulder]
        #expect(meta == nil && StubURLProtocol.recorded(for: origin).isEmpty)
        #expect(BoulderByline.text(setBy: "a setter", meta: meta, members: nil) == "by a setter")
    }

    /// A second read would give the same person another made-up name on the other page.
    @Test func twoPagesShareOneAnswer() async {
        let (source, origin) = source { _ in (200, Data(Self.wallJSON.utf8)) }
        let model = VisitorWallModel()
        async let first: Void = model.load(from: source.makeVisitor())
        async let second: Void = model.load(from: source.makeVisitor())
        _ = await (first, second)
        await model.load(from: source.makeVisitor())
        #expect(StubURLProtocol.recorded(for: origin).count == 1)
        await model.read(from: source.makeVisitor())
        #expect(StubURLProtocol.recorded(for: origin).count == 2)
    }

    @Test func aPageSwipedAwayDoesNotEndTheReadForTheOther() async {
        let (source, _) = source { _ in (200, Data(Self.wallJSON.utf8)) }
        let model = VisitorWallModel()
        let gone = Task { await model.load(from: source.makeVisitor()) }
        gone.cancel()
        await gone.value
        await model.load(from: source.makeVisitor())
        #expect(model.state != .unavailable && model.state != .loading)
    }

    @Test func withoutAnAnswerThePageStaysAndTheNextOneAsksAgain() async {
        let isOld = Mutex(true)
        let (source, _) = source { _ in isOld.withLock { $0 } ? (404, Data()) : (200, Data(Self.wallJSON.utf8)) }
        let model = VisitorWallModel()
        await model.load(from: source.makeVisitor())
        #expect(model.state == .unavailable)
        isOld.withLock { $0 = false }
        await model.load(from: source.makeVisitor())
        #expect(model.state != .unavailable)
        // Not public any more: what was read goes.
        isOld.withLock { $0 = true }
        await model.read(from: source.makeVisitor())
        #expect(model.state == .unavailable)
    }

    @Test func the3DViewIsTheSitesPageWithoutASession() async throws {
        let (source, origin) = source { _ in (200, Data(Self.wallJSON.utf8)) }
        let service = try #require(View3DServices.service(for: source) as? PublicView3DService)
        let page = "\(origin.absoluteString)/walls/\(WallPaths.id(wall))/3d?frame=app"
        #expect(try await service.session(wall, boulderId: nil) == View3DSession(url: try #require(URL(string: page)), expiresAt: nil))
        #expect(try await service.session(wall, boulderId: boulder).url.absoluteString == "\(page)&boulder=\(WallPaths.id(boulder))")
        #expect(StubURLProtocol.recorded(for: origin).allSatisfy { $0.httpMethod == "GET" && $0.url?.path().hasSuffix("/visitor") == true })
        await #expect(throws: PublicView3DService.noAnswer) { try await service.session(UUID(), boulderId: nil) }
    }

    @Test func anOlderInstanceOrAWallWithoutAModelOpensNo3DPage() async throws {
        let (old, _) = source { _ in (404, Data()) }
        #expect(await View3DServices.status(of: wall, in: old) == nil)
        await #expect(throws: PublicView3DService.noAnswer) { try await View3DServices.service(for: old).session(wall, boulderId: nil) }
        let (flat, _) = source { _ in (200, Data(#"{"activity":[],"members":[],"view3D":"NoGeometry"}"#.utf8)) }
        await #expect(throws: View3DError.unavailable(.noGeometry)) {
            try await View3DServices.service(for: flat).session(wall, boulderId: nil)
        }
    }

    @Test func onlyThe3DPageItselfIsAllowed() throws {
        let base = "https://blocwerk.app/walls/\(WallPaths.id(wall))"
        let policy = View3DNavigationPolicy(viewer: try #require(URL(string: "\(base)/3d?frame=app")), wallId: wall)
        for path in ["/3d", "/3d?boulder=1", "/shared/tok/3d?boulder=1"] {
            #expect(policy.allows(try #require(URL(string: base + path))), "\(path)")
        }
        for path in ["", "/", "/3dx", "/3d/more", "/boulders/3d", "/edit?x=/3d", "/x/3d", "/shared/../3d", "/shared/a/b/3d"] {
            #expect(!policy.allows(try #require(URL(string: base + path))), "\(path)")
        }
    }

    /// The site changes its address by script, which asks no navigation policy.
    @Test func aPageThatLeavesByScriptEndsTheView() async throws {
        let base = "https://blocwerk.app/walls/\(WallPaths.id(wall))"
        let viewer = try #require(URL(string: "\(base)/3d?frame=app"))
        var failures: [String] = []
        let delegate = View3DNavigationDelegate(policy: View3DNavigationPolicy(viewer: viewer, wallId: wall)) { failures.append($0) }
        let view = WKWebView()
        view.navigationDelegate = delegate
        delegate.watchAddress(of: view)
        view.loadHTMLString("<p>3D</p>", baseURL: viewer)
        try await until { !view.isLoading && view.url == viewer }
        _ = try await view.evaluateJavaScript("history.pushState({}, '', '\(base)/3d?boulder=1'); 1")
        try await until { view.url?.query() == "boulder=1" }
        #expect(failures.isEmpty)
        _ = try await view.evaluateJavaScript("history.pushState({}, '', '/walls'); 1")
        try await until { !failures.isEmpty }
        #expect(failures == ["The page left the 3D view, so it was closed. Try again to open it anew."])
    }

    /// Bounded, so that a web view that never gets there fails the test instead of holding it up.
    private func until(_ isDone: () -> Bool) async throws {
        for _ in 0..<500 where !isDone() {
            try await Task.sleep(for: .milliseconds(20))
        }
        try #require(isDone())
    }
}

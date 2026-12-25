import Foundation
import Testing
@testable import Blocwerk

/// A home wall the reader only visits: how the app knows it, and what the Walls tab reads for it.
@MainActor
struct PublicHomeTests {
    private let home = UUID()
    private let other = UUID()

    /// The instance: a profile with `home`, the access route's answer and the reader's walls.
    private func instance(
        home wall: UUID?, access: (Int, String) = (404, ""), walls: (Int, [UUID]) = (200, [])
    ) -> (APIProfileService, AccessRequestAPI, URL) {
        let (session, base) = StubURLProtocol.session { request in
            let path = request.url?.path() ?? ""
            if path == APIProfileService.path {
                let id = wall.map { "\"\($0)\"" } ?? "null"
                return (200, Data("""
                {"id":"\(UUID())","name":"A","accountName":"A","role":"User","memberSince":"2025-01-01T00:00:00+00:00",
                "homeWallId":\(id),"gradeScale":"font","notifications":{}}
                """.utf8))
            }
            if path == WallPaths.meWalls {
                let list = walls.1.map { #"{"id":"\#($0)","name":"W","memberCount":1,"hasPhoto":false}"# }
                return (walls.0, Data("[\(list.joined(separator: ","))]".utf8))
            }
            return (access.0, Data(access.1.utf8))
        }
        let client = APIClient(baseURL: base, session: session)
        return (APIProfileService(client: client), AccessRequestAPI(client: client), base)
    }

    private func standing(access: (Int, String), walls: (Int, [UUID]) = (200, [])) async -> WallStanding {
        let (service, api, _) = instance(home: home, access: access, walls: walls)
        return await WallStanding.read(home, access: api, service: service)
    }

    @Test func eachPhaseSaysMemberVisitorOrNothing() async {
        let words: [(String, WallStanding)] = [
            ("alreadyMember", .member), ("canRequest", .visitor), ("pending", .visitor), ("notAccepted", .visitor),
            ("notTakingRequests", .visitor), ("somethingNew", .unknown),
        ]
        for (word, expected) in words {
            #expect(await standing(access: (200, #"{"phase":"\#(word)"}"#)) == expected, "\(word)")
        }
    }

    @Test func onlyUnavailableWithoutTheWallInTheListIsGone() async {
        #expect(await standing(access: (404, ""), walls: (200, [other])) == .gone)
        #expect(await standing(access: (404, ""), walls: (200, [other, home])) == .member)
        #expect(await standing(access: (404, ""), walls: (503, [])) == .unknown)
        // A kiosk tablet lists only its own wall, so its refusal proves nothing.
        #expect(await standing(access: (403, ""), walls: (200, [other])) == .unknown)
        #expect(await standing(access: (503, ""), walls: (200, [other])) == .unknown)
        let offline = AccessRequestAPI(
            client: APIClient(baseURL: URL(string: "https://offline.test")!, session: OfflineURLProtocol.session()))
        let (service, _, _) = instance(home: home, walls: (200, [other]))
        #expect(await WallStanding.read(home, access: offline, service: service) == .unknown)
    }

    @Test func aMembersWallIsNotAskedAbout() async throws {
        let (service, api, base) = instance(home: home, access: (429, ""), walls: (200, [other, home]))
        #expect(try await TabBarState.readHome(from: service, access: api).standing == .member)
        let asked = StubURLProtocol.recorded(for: base).compactMap { $0.url?.path() }
        #expect(asked == [APIProfileService.path, WallPaths.meWalls])
    }

    @Test func noQuestionWithoutAHomeWallOrAnInstanceToAsk() async throws {
        let (service, api, base) = instance(home: nil)
        let read = try await TabBarState.readHome(from: service, access: api)
        #expect(read.standing == .unknown)
        #expect(StubURLProtocol.recorded(for: base).count == 1)
        let (second, _, unasked) = instance(home: home)
        #expect(try await TabBarState.readHome(from: second, access: nil).standing == .unknown)
        #expect(StubURLProtocol.recorded(for: unasked).count == 1)
    }

    @Test func nothingNewKeepsTheEarlierWordForTheSameWallOnly() {
        let bar = TabBarState()
        bar.apply(home: home, standing: .unknown, session: nil)
        #expect(bar.visitedWallId == nil)
        bar.apply(home: home, standing: .visitor, session: nil)
        #expect(bar.visitedWallId == home)
        bar.apply(home: home, standing: .unknown, session: nil)
        #expect(bar.visitedWallId == home)
        bar.apply(home: other, standing: .unknown, session: nil)
        #expect(bar.visitedWallId == nil)
        bar.apply(home: other, standing: .visitor, session: nil)
        bar.apply(home: other, standing: .member, session: nil)
        #expect(bar.visitedWallId == nil)
        bar.apply(home: other, standing: .visitor, session: nil)
        bar.reset()
        #expect(bar.visitedWallId == nil)
    }

    @Test func aGoneHomeWallCountsAsNone() {
        let bar = TabBarState()
        bar.apply(home: home, standing: .gone, session: nil)
        #expect(bar.home == .some(nil))
        #expect(bar.visitedWallId == nil)
    }

    @Test func joiningTheHomeWallEndsTheVisit() {
        let bar = TabBarState()
        bar.homeSaved(home, standing: .visitor)
        bar.joined(other)
        #expect(bar.visitedWallId == home)
        bar.joined(home)
        #expect(bar.visitedWallId == nil)
        #expect(bar.homeWallId == home)
    }

    @Test func aLinkToAWallOneOnlyVisitsMarksIt() async {
        let bar = TabBarState()
        bar.homeSaved(home, standing: .visitor)
        let (service, api, base) = instance(home: home, access: (200, #"{"phase":"canRequest"}"#), walls: (200, []))
        #expect(await bar.askAboutLink(to: other, access: api, service: service) == .visitor)
        #expect(bar.visitedWalls == [home, other])
        #expect(bar.visitedWallId == home, "the home wall keeps its own mark")
        let asked = StubURLProtocol.recorded(for: base).count
        #expect(await bar.askAboutLink(to: home, access: api, service: service) == nil)
        #expect(StubURLProtocol.recorded(for: base).count == asked, "the home wall has its own read")
        #expect(await bar.askAboutLink(to: other, access: nil, service: service) == nil)
        #expect(bar.visitedWalls == [home, other])
        let pages: [WallRoute] = [.wall(other), .wallSettings(other), .wall(home), .wallSettings(home), .chooseHome]
        #expect(WallsTabRules.reachable(pages, visitedWalls: bar.visitedWalls) == [.wall(other), .wall(home), .chooseHome])
    }

    @Test func aLinksMarkGoesWithMembershipAndWithTheAccount() async {
        let bar = TabBarState()
        let (unanswered, noAnswer, _) = instance(home: nil, access: (503, ""), walls: (200, []))
        let (own, api, _) = instance(home: nil, access: (404, ""), walls: (200, [other]))
        let (gone, closed, _) = instance(home: nil, access: (404, ""), walls: (200, []))
        #expect(await bar.askAboutLink(to: other, access: noAnswer, service: unanswered) == .unknown)
        #expect(bar.visitedWalls.isEmpty)
        bar.linkOpened(other, .visitor)
        #expect(await bar.askAboutLink(to: other, access: noAnswer, service: unanswered) == .unknown)
        #expect(bar.visitedWalls == [other], "no answer changes nothing")
        #expect(await bar.askAboutLink(to: other, access: api, service: own) == .member)
        #expect(bar.visitedWalls.isEmpty)
        bar.linkOpened(other, .visitor)
        #expect(await bar.askAboutLink(to: other, access: closed, service: gone) == .gone)
        #expect(bar.visitedWalls.isEmpty)
        let ends: [@MainActor () -> Void] = [{ bar.joined(other) }, { bar.reset() }]
        for end in ends {
            bar.linkOpened(other, .visitor)
            end()
            #expect(bar.visitedWalls.isEmpty)
        }
    }

    @Test func anAnswerFromBeforeJoiningOrAnotherAccountDoesNotCount() async {
        let changes: [@MainActor @Sendable (TabBarState) -> Void] = [{ [other] in $0.joined(other) }, { $0.reset() }]
        for change in changes {
            let bar = TabBarState()
            let (_, api, _) = instance(home: nil, access: (200, #"{"phase":"canRequest"}"#))
            let service = ChangingWallsService { change(bar) }
            #expect(await bar.askAboutLink(to: other, access: api, service: service) == nil)
            #expect(bar.visitedWalls.isEmpty)
        }
    }

    @Test func theHomeWallsOwnReadReplacesALinksMark() {
        let bar = TabBarState()
        bar.linkOpened(home, .visitor)
        bar.homeSaved(home, standing: .unknown)
        #expect(bar.visitedWalls == [home])
        bar.homeSaved(home, standing: .member)
        #expect(bar.visitedWalls.isEmpty)
    }

    @Test func theProfileCardKnowsFromTheReadersWalls() {
        let own = [MeWall(id: home, name: "Own", memberCount: 1, hasPhoto: false, photoSha: nil)]
        #expect(WallStanding.choice(home, own: own) == .member)
        #expect(WallStanding.choice(other, own: own) == .visitor)
        #expect(WallStanding.choice(other, own: []) == .visitor)
        #expect(WallStanding.choice(other, own: nil) == .unknown)
        #expect(WallStanding.choice(nil, own: own) == .unknown)
    }

    @Test func theProfileSaysWhetherTheWallsWereRead() async {
        for (status, isRead) in [(200, true), (503, false)] {
            let (service, _, _) = instance(home: home, walls: (status, [home]))
            let model = ProfileViewModel(service: service)
            #expect(!model.wallsRead && !model.wallsFailed)
            await model.load()
            #expect(model.wallsRead == isRead)
            #expect(model.wallsFailed == !isRead)
        }
    }

    private var sources: (account: any WallDataSource, visited: any WallDataSource) {
        (FixtureWallDataSource(), FixtureWallDataSource(readOnlyWall: home))
    }

    private func read(_ route: WallRoute, visiting wallId: UUID?) -> String? {
        WallsTabRules.routeSource(
            route, base: sources.account, demo: nil, demoWallId: nil,
            visited: wallId == nil ? nil : sources.visited, visitedWallId: wallId)?.cacheIdentity
    }

    @Test func aVisitedWallsPagesReadThePublicSourceOrNothing() {
        let boulder = UUID()
        let open: [WallRoute] = [
            .wall(home), .wallPage(wallId: home, page: .boulders), .boulder(wallId: home, boulderId: boulder),
            .view3D(wallId: home, boulderId: nil), .holdInventory(home),
        ]
        for route in open {
            #expect(read(route, visiting: home) == "demo-fixtures", "\(route)")
        }
        let refused: [WallRoute] = [
            .newBoulder(wallId: home, variantOf: nil), .editBoulder(wallId: home, boulderId: boulder),
            .markVariants(wallId: home, boulderId: boulder), .wallSettings(home), .wallScan(home), .scanFirst(home),
            .panelPhotos(home), .wallDangerZone(home), .holdEditor(home), .panelLinks(home),
            .member(UUID(), wallId: home),
        ]
        for route in refused {
            #expect(read(route, visiting: home) == nil, "\(route)")
        }
        for route in [WallRoute.wall(other), .wallSettings(other), .gym(UUID()), .chooseHome] {
            #expect(read(route, visiting: home) == "fixtures", "\(route)")
        }
        #expect(read(.wall(home), visiting: nil) == "fixtures")
        #expect(read(.wallSettings(home), visiting: nil) == "fixtures")
    }

    @Test func aVisitsCacheGoesWithItsLastPageAndNotBefore() {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let public_ = PublicWallDataSource(wallId: home, root: root)
        let visits = VisitedWalls { _ in VisitedWall(source: public_) }
        let kept = { public_.http.store.count(prefix: "") }
        #expect(visits.visit(of: home, marked: []) == nil)
        #expect(!visits.isOpen(home))
        let visit = visits.visit(of: home, marked: [home])
        #expect(visits.isOpen(home) && !visits.isOpen(other))
        public_.http.store.save(Data("x".utf8), for: "a.json")
        // The mark is gone, but the page is still open: it does not switch.
        #expect(visits.visit(of: home, marked: []) === visit)
        visits.keep([.wall(home), .boulder(wallId: home, boulderId: UUID())], sheet: nil)
        visits.keep([.boulder(wallId: home, boulderId: UUID())], sheet: nil)
        #expect(kept() == 1)
        #expect(visits.ended == 0)
        visits.keep([], sheet: nil)
        #expect(kept() == 0)
        #expect(visits.ended == 1, "the page is told")
        #expect(visits.visit(of: home, marked: []) == nil)
        _ = visits.visit(of: home, marked: [home])
        public_.http.store.save(Data("x".utf8), for: "a.json")
        visits.keep([], sheet: home)
        #expect(kept() == 1)
    }
}

/// Something changes while the reader's walls are read.
private struct ChangingWallsService: ProfileService {
    let cacheIdentity = "changing"
    let change: @MainActor @Sendable () -> Void

    func profile() async throws -> MeProfile {
        throw APIError.status(404)
    }

    func update(_ patch: ProfilePatch) async throws -> MeProfile {
        throw APIError.status(404)
    }

    func walls() async throws -> [MeWall] {
        await change()
        return []
    }

    func member(_ id: UUID, windowDays: Int, groupBy: String) async throws -> UserProfile? {
        nil
    }
}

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
        #expect(visits.visit(of: home, marked: nil) == nil)
        #expect(!visits.isOpen(home))
        let visit = visits.visit(of: home, marked: home)
        #expect(visits.isOpen(home) && !visits.isOpen(other))
        public_.http.store.save(Data("x".utf8), for: "a.json")
        // The mark is gone, but the page is still open: it does not switch.
        #expect(visits.visit(of: home, marked: nil) === visit)
        visits.keep([.wall(home), .boulder(wallId: home, boulderId: UUID())], sheet: nil)
        visits.keep([.boulder(wallId: home, boulderId: UUID())], sheet: nil)
        #expect(kept() == 1)
        #expect(visits.ended == 0)
        visits.keep([], sheet: nil)
        #expect(kept() == 0)
        #expect(visits.ended == 1, "the page is told")
        #expect(visits.visit(of: home, marked: nil) == nil)
        _ = visits.visit(of: home, marked: home)
        public_.http.store.save(Data("x".utf8), for: "a.json")
        visits.keep([], sheet: home)
        #expect(kept() == 1)
    }
}

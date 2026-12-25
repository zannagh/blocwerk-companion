import Foundation
import SwiftUI
import Testing
@testable import Blocwerk

/// When the Walls tab shows the demo wall, and how it reads it: signed out, signed in with no wall, with a wall.
@MainActor
struct DemoSwitchTests {
    private static let instance = URL(string: "https://blocwerk.app")!
    private static let demoWallId = UUID()

    private static func demo(token: String = "rt_abc", wallId: UUID = demoWallId) -> ShareTokenWallDataSource {
        ShareTokenWallDataSource(
            instance: instance, wallId: wallId, name: "Demo", token: token, session: .shared,
            root: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
    }

    private static var account: HTTPWallDataSource {
        HTTPWallDataSource(client: APIClient(baseURL: instance, authorizer: BearerAuthorizer(key: "bwk_x")))
    }

    private static func list(_ count: Int) -> WallListState {
        let walls = (0..<count).map { WallSummary(id: UUID(), name: "Wall \($0)", photoSha: nil, boulderCount: 0) }
        return .loaded(WallList(walls: walls))
    }

    @Test func signedOutTheTabAsksForTheDemoOnceTheKeyIsRead() {
        #expect(WallsTabRules.loadsDemo(isSignedIn: false, keyRead: true))
        #expect(!WallsTabRules.loadsDemo(isSignedIn: false, keyRead: false))
        #expect(!WallsTabRules.loadsDemo(isSignedIn: true, keyRead: true))
    }

    @Test func theDemoIsOfferedBelowAnEmptyListAndGoesWithTheFirstWall() {
        #expect(WallsTabRules.demoSwitch(isReadOnly: false, list: Self.list(0)) == .offer)
        #expect(WallsTabRules.demoSwitch(isReadOnly: false, list: Self.list(1)) == .forget)
        #expect(WallsTabRules.demoSwitch(isReadOnly: false, list: .loading) == .keep)
        #expect(WallsTabRules.demoSwitch(isReadOnly: false, list: .failed("offline")) == .keep)
        // Signed out the demo is the list itself: never forgotten for being there.
        #expect(WallsTabRules.demoSwitch(isReadOnly: true, list: Self.list(1)) == .keep)
    }

    @Test func theOfferedDemoWallReadsThroughItsOwnSource() {
        let demo = Self.demo()
        let account = Self.account
        let routes: [WallRoute] = [
            .wall(Self.demoWallId), .boulder(wallId: Self.demoWallId, boulderId: UUID()),
            .view3D(wallId: Self.demoWallId, boulderId: nil),
        ]
        for route in routes {
            let read = WallsTabRules.routeSource(route, base: account, demo: demo, demoWallId: Self.demoWallId)
            #expect(read?.isReadOnly == true, "\(route)")
            #expect(read?.cacheIdentity == demo.cacheIdentity)
        }
        let own = WallsTabRules.routeSource(.wall(UUID()), base: account, demo: demo, demoWallId: Self.demoWallId)
        #expect(own?.isReadOnly == false)
        let profile = WallsTabRules.routeSource(.member(UUID()), base: account, demo: demo, demoWallId: Self.demoWallId)
        #expect(profile?.isReadOnly == false)
        let noDemo = WallsTabRules.routeSource(.wall(Self.demoWallId), base: account, demo: nil, demoWallId: nil)
        #expect(noDemo?.isReadOnly == false)
    }

    @Test func signedOutWithoutADemoTheTabSaysWhy() {
        #expect(WallsTabRules.signedOutScreen(.idle) == .loading)
        #expect(WallsTabRules.signedOutScreen(.loading) == .loading)
        #expect(WallsTabRules.signedOutScreen(.failed("x")) == .failed("x"))
        #expect(WallsTabRules.signedOutScreen(.missing) == .signIn)
    }

    @Test func everyWallRouteNamesItsWall() {
        let wall = UUID()
        #expect(WallRoute.wall(wall).wallId == wall)
        #expect(WallRoute.wallSettings(wall).wallId == wall)
        #expect(WallRoute.markVariants(wallId: wall, boulderId: UUID()).wallId == wall)
        #expect(WallRoute.createWall.wallId == nil)
        #expect(WallRoute.member(wall).wallId == nil)
    }

    @Test func withoutASourceTheWallScreensOnlyLook() {
        var values = EnvironmentValues()
        #expect(values.wallIsReadOnly)
        #expect(values.wallGates == WallGates(isReadOnly: true))
        values.wallDataSource = Self.account
        #expect(!values.wallGates.isReadOnly)
        values.wallDataSource = Self.demo()
        #expect(values.wallGates.isReadOnly)
        #expect(values.wallGates.offersCommentSignIn)
        #expect(!WallGates(isReadOnly: false).offersCommentSignIn)
    }

    @Test func aRotatedTokenDropsTheServicesMadeForTheOldOne() {
        var shelf = ServiceShelf<String>()
        let first = Self.demo(token: "rt_one")
        let rotated = Self.demo(token: "rt_two")
        let account = Self.account
        #expect(shelf.service(for: first) { "one" } == "one")
        #expect(shelf.service(for: account) { "account" } == "account")
        #expect(shelf.service(for: first) { "again" } == "one")
        #expect(shelf.service(for: rotated) { "two" } == "two")
        #expect(shelf.services.count == 2)
        #expect(shelf.services[first.serviceIdentity] == nil)
        #expect(shelf.services[account.serviceIdentity] == "account")
        // A 3D status kept for the old token's wall goes too; the current one's stays.
        #expect(ServiceShelf<Int>.isStale("\(first.serviceIdentity)|\(UUID())", for: rotated))
        #expect(!ServiceShelf<Int>.isStale("\(rotated.serviceIdentity)|\(UUID())", for: rotated))
        #expect(!ServiceShelf<Int>.isStale(account.serviceIdentity, for: rotated))
        #expect(!ServiceShelf<Int>.isStale(first.serviceIdentity, for: account))
    }
}

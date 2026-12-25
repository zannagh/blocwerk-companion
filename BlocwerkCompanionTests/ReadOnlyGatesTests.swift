import Foundation
import Testing
@testable import Blocwerk

/// Every read-only gate: each fails here when its `isReadOnly` check is taken out.
@MainActor
struct ReadOnlyGatesTests {
    private static let instance = URL(string: "https://blocwerk.app")!
    private static let other = URL(string: "https://other.example")!

    private static func demo(token: String = "rt_abc", wallId: UUID = WallFixtureIDs.wide) -> ShareTokenWallDataSource {
        ShareTokenWallDataSource(
            instance: instance, wallId: wallId, name: "Demo", token: token, session: .shared,
            root: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
    }

    private static var account: HTTPWallDataSource {
        HTTPWallDataSource(client: APIClient(baseURL: instance, authorizer: BearerAuthorizer(key: "bwk_x")))
    }

    @Test func aReadOnlyReaderGetsNoWriteControl() {
        let gates = WallGates(isReadOnly: true)
        #expect(!gates.offersNewWall)
        #expect(!gates.offersJoinCard)
        #expect(!gates.showsLookOverBanner)
        #expect(!gates.showsInviteRow)
        #expect(!gates.showsManageCard)
        #expect(!gates.offersLeaving(isMember: true))
        #expect(!gates.showsMembersPage)
        #expect(!gates.showsActivityPage)
        #expect(!gates.showsTemperature)
        #expect(!gates.linksProfiles)
        #expect(!gates.showsClimberActions)
        #expect(!gates.showsBoulderActionsSection)
        #expect(!gates.showsBoulderActivity)
        #expect(!gates.isAdmin(true))
        #expect(gates.canEdit(true) == false)
        #expect(gates.canEdit(nil) == false)
        #expect(!gates.offersNewBoulder(hasHolds: true))
        #expect(!gates.offersRestore(true))
        #expect(!gates.acceptsComments(isDraft: false))
        #expect(gates.variantLink(isDraft: false) == .signIn)
        #expect(gates.variantLink(isDraft: true) == .none)
        #expect(!gates.offersEdit(said: true, isHistoric: false))
        #expect(!gates.offersMarkVariant(said: true, isDraft: false, isArchived: false, isHistoric: false))
    }

    @Test func aClimberKeepsEveryControlTheInstanceOffers() {
        let gates = WallGates(isReadOnly: false)
        #expect(gates.offersNewWall && gates.offersJoinCard)
        #expect(gates.showsLookOverBanner && gates.showsInviteRow && gates.showsManageCard)
        #expect(gates.offersLeaving(isMember: true) && !gates.offersLeaving(isMember: false))
        #expect(gates.showsMembersPage && gates.showsActivityPage && gates.showsTemperature)
        #expect(gates.linksProfiles && gates.showsClimberActions && gates.showsBoulderActionsSection && gates.showsBoulderActivity)
        #expect(gates.isAdmin(true) && !gates.isAdmin(false))
        #expect(gates.canEdit(nil) == nil && gates.canEdit(true) == true)
        #expect(gates.offersNewBoulder(hasHolds: true) && !gates.offersNewBoulder(hasHolds: false))
        #expect(gates.offersRestore(true) && !gates.offersRestore(false))
        #expect(gates.acceptsComments(isDraft: false) && !gates.acceptsComments(isDraft: true))
        #expect(gates.variantLink(isDraft: false) == .add)
        #expect(gates.offersEdit(said: nil, isHistoric: false) && !gates.offersEdit(said: true, isHistoric: true))
        #expect(gates.offersMarkVariant(said: nil, isDraft: false, isArchived: false, isHistoric: false))
        #expect(!gates.offersMarkVariant(said: false, isDraft: false, isArchived: false, isHistoric: false))
    }

    @Test func aReadOnlyReadersMarksAreNeverSent() {
        let demo = Self.demo()
        // The demo has an instance client (its token one); only the read-only check keeps it from writing.
        #expect(demo.instanceSource != nil)
        #expect(MarkQueues.writer(for: demo) is UnsentMarkWriter)
        #expect(MarkQueues.writer(for: Self.account) is HTTPMarkWriter)
        #expect(MarkQueues.writer(for: FixtureWallDataSource()) is UnsentMarkWriter)
    }

    @Test func aReadOnlyReaderHasNoOwnRowsToPoll() {
        let demo = Self.demo()
        // The demo is a feed (its wall reloads live), but it has no reader rows of its own.
        #expect((demo as any WallDataSource) is any WallFeedSource)
        #expect(WallsTabRules.feedToPoll(demo, isActive: true) == nil)
        #expect(WallsTabRules.feedToPoll(Self.account, isActive: true) != nil)
        #expect(WallsTabRules.feedToPoll(Self.account, isActive: false) == nil)
    }

    @Test func theTabReadsTheAccountWhenSignedInElseTheActiveInstancesDemo() {
        let demo = Self.demo()
        let client = APIClient(baseURL: Self.instance, authorizer: BearerAuthorizer(key: "bwk_x"))
        let signedIn = WallsTabRules.source(
            fixtures: nil, isSignedIn: true, client: client, active: Self.instance, demoInstance: Self.instance,
            demo: demo)
        #expect(signedIn is HTTPWallDataSource)
        #expect(signedIn?.isReadOnly == false)
        let signedOut = WallsTabRules.source(
            fixtures: nil, isSignedIn: false, client: nil, active: Self.instance, demoInstance: Self.instance, demo: demo)
        #expect(signedOut?.isReadOnly == true)
        #expect(signedOut?.cacheIdentity == demo.cacheIdentity)
        let otherInstance = WallsTabRules.source(
            fixtures: nil, isSignedIn: false, client: nil, active: Self.other, demoInstance: Self.instance, demo: demo)
        #expect(otherInstance == nil)
        let noInstanceYet = WallsTabRules.source(
            fixtures: nil, isSignedIn: false, client: nil, active: nil, demoInstance: Self.instance, demo: demo)
        #expect(noInstanceYet?.isReadOnly == true)
        let fixtures = WallsTabRules.source(
            fixtures: FixtureWallDataSource(), isSignedIn: false, client: nil, active: nil, demoInstance: nil, demo: demo)
        #expect(fixtures is FixtureWallDataSource)
    }

    @Test func anInviteOpenedOnTheDemoWaitsForTheSignIn() async {
        let model = JoinWallModel()
        let link = URL(string: "blocwerk-companion://join/abcdefgh12")!
        model.receive(link, active: Self.instance, known: [Self.instance], signedIn: false)
        let canJoinOnDemo = WallsTabRules.offersInvites(Self.demo())
        #expect(!canJoinOnDemo)
        // Not offered on the demo (where a Join would be refused and drop it), and no preview is asked.
        #expect(model.offered(canJoin: canJoinOnDemo) == nil)
        let (session, base) = StubURLProtocol.session { _ in (404, Data()) }
        let previews = APIWallMembersService(
            client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_x"), session: session))
        await model.loadPreview(service: previews, canJoin: canJoinOnDemo)
        #expect(StubURLProtocol.recorded(for: base).isEmpty)
        let waiting = model.pending
        #expect(waiting?.token == "abcdefgh12" && waiting?.openedBeforeSignIn == true && waiting?.origin == Self.instance)
        // Signed in, the same invite is offered.
        let canJoinSignedIn = WallsTabRules.offersInvites(Self.account)
        #expect(model.offered(canJoin: canJoinSignedIn) == waiting)
        await model.loadPreview(service: previews, canJoin: canJoinSignedIn)
        #expect(StubURLProtocol.recorded(for: base).count == 1)
    }

    @Test func aNewTokenOrWallGetsServicesWithIt() throws {
        let first = Self.demo(token: "rt_one")
        let rotated = Self.demo(token: "rt_two")
        let otherWall = Self.demo(token: "rt_one", wallId: UUID())
        #expect(first.cacheIdentity == rotated.cacheIdentity)
        for source in [first, rotated, otherWall] {
            let token = (source.http.client.authorizer as? ShareTokenAuthorizer)?.token
            let view3D = try #require(View3DServices.service(for: source) as? HTTPView3DService)
            let admin = try #require(WallAdmins.service(for: source, readerId: nil) as? HTTPWallAdminService)
            let actions = try #require(BoulderActionServices.service(for: source) as? HTTPBoulderActionService)
            for client in [view3D.client, admin.client, actions.client] {
                let authorizer = try #require(client.authorizer as? ShareTokenAuthorizer)
                #expect(authorizer.token == token)
                #expect(authorizer.wallId == source.wallId)
            }
        }
    }
}

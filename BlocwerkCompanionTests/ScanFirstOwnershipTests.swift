import Foundation
import Testing
@testable import Blocwerk

/// Whose waiting scan-first walls are offered: only the account that made them, on the instance it made them on; they
/// go with a sign-out or a delete; stale ones (deleted, no longer the reader's to manage, given a 3D model since) are
/// forgotten without a word; several are kept, newest first.
@MainActor
struct ScanFirstOwnershipTests {
    private let instance = URL(string: "https://blocwerk.invalid")!
    private let first = UUID()
    private let second = UUID()
    private let memory = ScanFirstMemory.isolated()

    private func owner(_ account: UUID) -> ScanFirstOwner {
        ScanFirstOwner(instance: instance, account: account)
    }

    private func pending(_ wallId: UUID = UUID(), name: String = "Garage", for account: UUID) -> ScanFirstPending {
        ScanFirstPending(wallId: wallId, wallName: name, owner: owner(account))
    }

    private func newWall(for account: UUID, _ check: ScanFirstCheck = .none) async -> WallCreateModel {
        let model = WallCreateModel(memory: memory)
        model.owner = owner(account)
        await model.lookForPendingScan(check)
        return model
    }

    private func signedIn(as account: UUID) async throws -> AuthStore {
        let (session, base) = StubURLProtocol.session { request in
            request.url?.path() == "/api/v1/me/account"
                ? (200, Data(#"{"id":"\#(account.uuidString)","displayName":"A","keyName":"k"}"#.utf8))
                : (200, Data())
        }
        let credentials = InMemoryCredentialStore()
        let auth = AuthStore(credentials: credentials, session: session)
        auth.scanFirstMemory = memory
        auth.healthMemory = HealthMemory(
            directory: FileManager.default.temporaryDirectory.appending(path: "health-\(UUID().uuidString)", directoryHint: .isDirectory))
        auth.backgroundAccounts = UserDefaults(suiteName: "background-\(UUID().uuidString)")!
        try credentials.save("bwk_one", for: base)
        await auth.load(instance: base)
        return auth
    }

    // MARK: - Per account

    @Test func aSecondUserOnTheSameInstanceSeesNothing() async {
        let wall = pending(for: first)
        memory.save(wall)

        let other = await newWall(for: second)
        #expect(other.pendingScan == nil && memory.pending(wall.wallId, for: owner(second)) == nil)
        #expect(await newWall(for: first).pendingScan == wall)
    }

    @Test func signingOutForgetsTheAccountsWallsOnly() async throws {
        let auth = try await signedIn(as: first)
        let base = try #require(auth.instance)
        let mine = ScanFirstPending(wallId: UUID(), wallName: "Garage", owner: ScanFirstOwner(instance: base, account: first))
        let theirs = ScanFirstPending(wallId: UUID(), wallName: "Shed", owner: ScanFirstOwner(instance: base, account: second))
        let elsewhere = pending(for: first)
        [mine, theirs, elsewhere].forEach(memory.save)

        await auth.signOut()

        #expect(memory.load(for: mine.owner).isEmpty)
        #expect(memory.load(for: theirs.owner) == [theirs] && memory.load(for: elsewhere.owner) == [elsewhere])
    }

    @Test func aRevokedKeyForgetsTheAccountsWalls() async throws {
        let auth = try await signedIn(as: first)
        let base = try #require(auth.instance)
        let mine = ScanFirstPending(wallId: UUID(), wallName: "Garage", owner: ScanFirstOwner(instance: base, account: first))
        let theirs = ScanFirstPending(wallId: UUID(), wallName: "Shed", owner: ScanFirstOwner(instance: base, account: second))
        [mine, theirs].forEach(memory.save)

        auth.keyStoppedWorking("bwk_one")

        #expect(memory.load(for: mine.owner).isEmpty)
        #expect(memory.load(for: theirs.owner) == [theirs])
    }

    @Test func anOwnerSwitchedDuringTheCheckNeverSeesTheOldOnesWall() async {
        let wall = pending(for: first)
        memory.save(wall)
        let model = WallCreateModel(memory: memory)
        model.owner = owner(first)
        let switching = ScanFirstCheck(
            walls: { [wall] in
                await MainActor.run { model.owner = self.owner(self.second) }
                return [.scanFirst(wall.wallId)]
            },
            status: { _ in .noGeometry })

        await model.lookForPendingScan(switching)

        #expect(model.pendingScan == nil)
    }

    @Test func signingOutOfAnotherInstanceForgetsEveryWallThere() async throws {
        let auth = try await signedIn(as: first)
        let base = try #require(auth.instance)
        memory.save(ScanFirstPending(wallId: UUID(), wallName: "Garage", owner: ScanFirstOwner(instance: base, account: first)))
        let kept = pending(for: first)
        memory.save(kept)
        await auth.load(instance: nil)

        await auth.signOut(of: base)

        #expect(memory.load(for: ScanFirstOwner(instance: base, account: first)).isEmpty)
        #expect(memory.load(for: kept.owner) == [kept])
    }

    // MARK: - Without a known account

    @Test func createWallAndScanWaitsForTheAccount() async {
        let (session, base) = StubURLProtocol.session { _ in (500, Data()) }
        let admin = HTTPWallAdminService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_a"), session: session))
        let model = WallCreateModel(memory: memory)
        model.form = WallCreateForm(name: "Garage", angle: 30)
        model.start = .scan

        await model.submit(admin)

        #expect(model.failure == WallCreateModel.noAccountMessage && model.phase == .editing && model.created == nil)
        #expect(StubURLProtocol.recorded(for: base).isEmpty, "no wall is made that nobody could continue")
    }

    // MARK: - Stale walls

    @Test func aDeletedWallIsForgottenSilently() async {
        let wall = pending(for: first)
        memory.save(wall)
        let model = await newWall(for: first, .answering(walls: [.scanFirst(UUID())]))
        #expect(model.pendingScan == nil && model.failure == nil && memory.load(for: owner(first)).isEmpty)
    }

    @Test func aWallThatGotAModelIsForgottenSilently() async {
        let wall = pending(for: first)
        memory.save(wall)
        let model = await newWall(for: first, .answering(walls: [.scanFirst(wall.wallId)], status: .ok))
        #expect(model.pendingScan == nil && memory.load(for: owner(first)).isEmpty)
    }

    @Test func aWallTheReaderNoLongerManagesIsForgotten() async {
        let wall = pending(for: first)
        memory.save(wall)
        let model = await newWall(for: first, .answering(walls: [.scanFirst(wall.wallId, role: "Member")]))
        #expect(model.pendingScan == nil && memory.load(for: owner(first)).isEmpty)
    }

    @Test func aWallStillWaitingIsOffered() async {
        let wall = pending(for: first)
        memory.save(wall)
        let model = await newWall(for: first, .answering(walls: [.scanFirst(wall.wallId)]))
        #expect(model.pendingScan == wall && !model.isCheckingPending)
    }

    @Test func noAnswerNeverMakesAWallStale() async {
        let wall = pending(for: first)
        memory.save(wall)
        let model = await newWall(for: first, .answering(walls: nil, status: nil))
        #expect(model.pendingScan == wall && memory.load(for: owner(first)) == [wall])
    }

    @Test func deletingOrLeavingTheWallForgetsIt() async {
        let deleted = pending(WallFixtureIDs.wide, for: first)
        memory.save(deleted)
        let admin = WallAdminModel(wallId: WallFixtureIDs.wide, scanFirstMemory: memory)
        await admin.deleteWall(StubWallAdminService(source: FixtureWallDataSource()), confirmingName: "Wide")
        #expect(admin.isGone && memory.load(for: owner(first)).isEmpty)

        memory.save(deleted)
        let leaving = WallAdminModel(wallId: WallFixtureIDs.wide, scanFirstMemory: memory)
        let (session, base) = StubURLProtocol.session { _ in (200, Data()) }
        let http = HTTPWallAdminService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_a"), session: session))
        await leaving.leave(http, keepBetaVideos: false)
        #expect(leaving.isGone && memory.load(for: owner(first)).isEmpty)
    }

    // MARK: - Several walls

    @Test func aSecondScanFirstWallKeepsTheFirst() async {
        let older = pending(name: "Garage", for: first)
        let newer = pending(name: "Shed", for: first)
        memory.save(older)
        memory.save(newer)
        #expect(memory.load(for: owner(first)) == [newer, older])

        // New Wall offers the newest; set aside, the older one comes next, then the form.
        let model = await newWall(for: first)
        #expect(model.pendingScan == newer)
        await model.setPendingScanAside(.none)
        #expect(model.pendingScan == older)
        await model.setPendingScanAside(.none)
        #expect(model.pendingScan == nil && memory.load(for: owner(first)).isEmpty)
    }

    @Test func aStaleNewestWallLetsTheNextBeOffered() async {
        let older = pending(for: first)
        let newer = pending(for: first)
        memory.save(older)
        memory.save(newer)
        let model = await newWall(for: first, .answering(walls: [.scanFirst(older.wallId)]))
        #expect(model.pendingScan == older && memory.load(for: owner(first)) == [older])
    }

    @Test func onlyTheNewestFewAreKept() {
        let walls = (0...ScanFirstMemory.limit).map { _ in pending(for: first) }
        walls.forEach(memory.save)
        let theirs = pending(for: second)
        memory.save(theirs)
        #expect(memory.load(for: owner(first)) == Array(walls.reversed().prefix(ScanFirstMemory.limit)))
        #expect(memory.load(for: owner(second)) == [theirs])
    }
}

import Foundation
import Testing
@testable import Blocwerk

/// A scan being uploaded stays its owner's when somebody else signs in on the same iPhone and instance.
@MainActor
struct ScanUploadOwnerTests {
    private static let alex = MarkReader(accountId: UUID(), keyTag: "alex")
    private static let sam = MarkReader(accountId: UUID(), keyTag: "sam")
    private static let nobody = MarkReader()

    private let folder: URL
    private let package: ScanUploadPackage
    private let server: FakeScanServer
    private let store = MemoryScanUploadStore()
    private let network = FakeScanNetwork(.wifi)
    private let owners = ScanOwners(file: .temporaryDirectory.appending(path: "owners-\(UUID().uuidString).json"))

    init() throws {
        folder = try ScanUploadKit.package()
        package = try ScanUploadPackage.read(folder)
        server = FakeScanServer(package: package)
    }

    private func center(
        _ sender: FakeScanFileSender, stopScan: @escaping @Sendable (UUID) async -> Void = { _ in }
    ) -> ScanUploadCenter {
        let center = ScanUploadCenter(
            store: store, network: network, scansRoot: folder.deletingLastPathComponent(), owners: owners,
            stopBackground: { _ in }, stopScan: stopScan, sweepFiles: { _ in }
        ) { api, _ in
            var uploader = ScanUploader(api: api, large: sender, small: sender)
            uploader.sleep = { _ in }
            return uploader
        }
        center.offlinePause = .zero
        return center
    }

    private func client(_ key: String) -> APIClient {
        APIClient(baseURL: server.base, authorizer: BearerAuthorizer(key: key), session: server.session)
    }

    private func start(_ center: ScanUploadCenter) {
        center.start(
            folder: folder, scanId: package.scanId, wallId: ScanUploadKit.wall, wallName: "The Attic",
            allowsCellular: false, client: client("bwk_alex"), reader: Self.alex)
    }

    /// Every key a request of this scan carried: files, begin and commit.
    private func keys(_ sender: FakeScanFileSender) -> Set<String> {
        Set((sender.requests + StubURLProtocol.recorded(for: server.base)).compactMap { $0.value(forHTTPHeaderField: "Authorization") })
    }

    @Test func aScanMidwayDoesNotGoOnForSomebodyElse() async throws {
        let sender = FakeScanFileSender(server: server, pause: .milliseconds(300))
        let center = center(sender)
        start(center)
        #expect(await eventually { !sender.requests.isEmpty })

        await center.clientChanged(nil, reader: Self.nobody)
        await center.clientChanged(client("bwk_sam"), reader: Self.sam)
        _ = await eventually { center.record(package.scanId)?.status.isReceived == true }
        #expect(keys(sender) == ["Bearer bwk_alex"])
        #expect(center.record(package.scanId)?.status == .uploading, "kept, to go on when its owner is back")
    }

    /// Nothing reached the instance yet: whoever begins the scan there owns it.
    @Test func aScanWaitingForWiFiIsNotBegunBySomebodyElse() async throws {
        network.set(.cellular)
        let sender = FakeScanFileSender(server: server)
        let center = center(sender)
        start(center)
        #expect(await eventually { center.waitingForNetwork.contains(package.scanId) })
        #expect(server.begins == 0)

        await center.clientChanged(nil, reader: Self.nobody)
        await center.clientChanged(client("bwk_sam"), reader: Self.sam)
        network.set(.wifi)
        _ = await eventually { center.record(package.scanId)?.status.isReceived == true }
        #expect(server.begins == 0 && keys(sender).isEmpty, "sent with \(keys(sender))")
        #expect(center.record(package.scanId)?.status == .uploading)
    }

    /// Back with a new key: it goes on by itself, also when the instance names the account only later.
    @Test func itGoesOnByItselfWhenItsOwnerIsBack() async throws {
        let sender = FakeScanFileSender(server: server, pause: .milliseconds(100))
        let center = center(sender)
        start(center)
        #expect(await eventually { !sender.requests.isEmpty })
        await center.clientChanged(nil, reader: Self.nobody)

        let new = client("bwk_alex2")
        await center.clientChanged(new, reader: MarkReader(keyTag: "alex2"))
        #expect(!center.isRunning(package.scanId), "a new key alone does not say who it is")
        center.signIn(MarkReader(accountId: Self.alex.accountId, keyTag: "alex2"), client: new)
        #expect(await eventually { center.record(package.scanId)?.status.isReceived == true })
        #expect(keys(sender) == ["Bearer bwk_alex", "Bearer bwk_alex2"])
        #expect(center.record(package.scanId)?.ownerTag == "alex2" && owners.all()[folder.lastPathComponent]?.ownerTag == "alex2")
    }

    /// The key was withdrawn in the middle: kept as an upload under way, so nobody has to tap "Go on".
    @Test func aRejectedKeyDoesNotStopItForGood() async throws {
        server.answerBegin(401, "{}")
        let center = center(FakeScanFileSender(server: server))
        start(center)
        #expect(await eventually { !center.isRunning(package.scanId) })
        #expect(center.record(package.scanId)?.status == .uploading)
    }

    @Test func somebodyElseCanNeitherGoOnNorStartItOver() async throws {
        let sender = FakeScanFileSender(server: server)
        network.set(.cellular)
        let center = center(sender)
        start(center)
        center.pause(package.scanId)
        let before = center.record(package.scanId)
        network.set(.wifi)
        await center.clientChanged(client("bwk_sam"), reader: Self.sam)

        center.resume(package.scanId, client: client("bwk_sam"), reader: Self.sam)
        try await center.prepareAndStart(
            folder: folder, scanId: package.scanId, wallId: UUID(), wallName: "Sam's", allowsCellular: true, photos: [],
            client: client("bwk_sam"), reader: Self.sam)
        #expect(center.record(package.scanId) == before && !center.isRunning(package.scanId))
        #expect(server.begins == 0)
    }

    /// Recorded on another instance, never uploaded: somebody signed in here cannot send it or take it over.
    @Test func aScanOfAnotherInstanceIsNotSentFromHere() async throws {
        let owner = ScanOwner(Self.alex, instance: "there", host: "there.test")
        owners.set(owner, for: folder.lastPathComponent)
        let center = center(FakeScanFileSender(server: server))
        start(center)
        try await center.prepareAndStart(
            folder: folder, scanId: package.scanId, wallId: UUID(), wallName: "Sam's", allowsCellular: true, photos: [],
            client: client("bwk_sam"), reader: Self.sam)

        #expect(center.records.isEmpty && server.begins == 0)
        #expect(owners.all()[folder.lastPathComponent] == owner, "still its person's, once they are back there")
    }

    @Test func aListOfOwnersThatCannotBeReadIsNotWrittenOver() throws {
        let broken = Data("{ not json".utf8)
        try broken.write(to: owners.file)
        owners.set(ScanOwner(Self.sam, instance: "x", host: nil), for: "new")
        #expect(try Data(contentsOf: owners.file) == broken)
    }

    /// Signed out while the photos were copied into the scan.
    @Test func aStartThatEndsAfterTheSignOutWaitsForItsOwner() async throws {
        let gate = Gate()
        let sender = FakeScanFileSender(server: server)
        let center = center(sender, stopScan: { _ in await gate.wait() })
        let starting = Task {
            try await center.prepareAndStart(
                folder: folder, scanId: package.scanId, wallId: ScanUploadKit.wall, wallName: "The Attic", allowsCellular: false,
                photos: [], client: client("bwk_alex"), reader: Self.alex)
        }
        #expect(await eventually { center.preparing.contains(package.scanId) })
        await center.clientChanged(nil, reader: Self.nobody)
        await center.clientChanged(client("bwk_sam"), reader: Self.sam)
        gate.open()
        try await starting.value
        try await Task.sleep(for: .milliseconds(200))

        #expect(center.record(package.scanId)?.status == .uploading && !center.isRunning(package.scanId))
        #expect(server.begins == 0 && keys(sender).isEmpty)
        await center.clientChanged(client("bwk_alex"), reader: Self.alex)
        #expect(await eventually { center.record(package.scanId)?.status.isReceived == true })
        #expect(keys(sender) == ["Bearer bwk_alex"])
    }

    /// A record of an older version has no owner: it waits until the reader says it is theirs.
    @Test func anOldUploadAsksFirst() async throws {
        network.set(.cellular)
        let first = center(FakeScanFileSender(server: server))
        start(first)
        var old = try #require(first.record(package.scanId))
        first.pause(package.scanId)
        (old.ownerId, old.ownerTag) = (nil, nil)
        let text = String(decoding: try JSONEncoder().encode(old), as: UTF8.self)
        #expect(!text.contains("owner"))
        store.save([try JSONDecoder().decode(ScanUploadRecord.self, from: Data(text.utf8))])
        network.set(.wifi)

        let sender = FakeScanFileSender(server: server)
        let center = center(sender)
        await center.start(client: client("bwk_sam"), reader: Self.sam)
        #expect(!center.isRunning(package.scanId) && server.begins == 0)
        center.resume(package.scanId, client: client("bwk_sam"), reader: Self.sam)
        #expect(await eventually { center.record(package.scanId)?.status.isReceived == true })
        #expect(center.record(package.scanId)?.ownerId == Self.sam.accountId)
    }
}

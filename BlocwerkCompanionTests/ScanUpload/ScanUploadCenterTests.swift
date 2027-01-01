import Foundation
import Testing
@testable import Blocwerk

/// The center that runs scan uploads: the Wi-Fi rule, pause and resume, refusals kept on the record, and going on
/// after a relaunch with the client of the upload's instance.
@MainActor
struct ScanUploadCenterTests {
    @MainActor
    private struct Rig {
        let folder: URL
        let package: ScanUploadPackage
        let server: FakeScanServer
        let sender: FakeScanFileSender
        let network: FakeScanNetwork
        let store = MemoryScanUploadStore()
        let stopped = Recorder<String?>()
        let stoppedScans = Recorder<UUID>()
        let swept = Recorder<Set<UUID>>()
        let client: APIClient
        let reader = MarkReader(accountId: UUID(), keyTag: "k")
        let owners = ScanOwners(file: .temporaryDirectory.appending(path: "owners-\(UUID().uuidString).json"))

        init(network: ScanNetwork = .wifi, pause: Duration = .zero) throws {
            folder = try ScanUploadKit.package()
            package = try ScanUploadPackage.read(folder)
            server = FakeScanServer(package: package)
            sender = FakeScanFileSender(server: server, pause: pause)
            self.network = FakeScanNetwork(network)
            client = ScanUploadKit.client(server.session, server.base)
        }

        /// `stopping`, when given, holds every stop of background tasks until it is opened; `sweeping` the launch sweep.
        func center(stopping: Gate? = nil, sweeping: Gate? = nil) -> ScanUploadCenter {
            let sender = sender
            let stopped = stopped
            let stoppedScans = stoppedScans
            let swept = swept
            let center = ScanUploadCenter(
                store: store, network: network, scansRoot: folder.deletingLastPathComponent(), owners: owners,
                stopBackground: { origin in
                    _ = stopped.add(origin)
                    await stopping?.wait()
                },
                stopScan: { _ = stoppedScans.add($0) },
                sweepFiles: { uploading in
                    _ = swept.add(uploading)
                    await sweeping?.wait()
                }
            ) { api, _ in
                var uploader = ScanUploader(api: api, large: sender, small: sender)
                uploader.sleep = { _ in }
                return uploader
            }
            center.offlinePause = .zero
            return center
        }

        func start(_ center: ScanUploadCenter, cellular: Bool = false) {
            center.start(
                folder: folder, scanId: package.scanId, wallId: ScanUploadKit.wall, wallName: "The Attic",
                allowsCellular: cellular, client: client, reader: reader)
        }
    }

    @Test func anUploadRunsToReceivedAndIsKept() async throws {
        let rig = try Rig()
        let center = rig.center()
        // What a recovered scan keeps from before is no longer needed once the instance has the scan.
        let kept = rig.folder.appending(path: RecoveryBackup.manifestName)
        try Data([1]).write(to: kept)

        rig.start(center)

        #expect(await eventually { center.record(rig.package.scanId)?.status.isReceived == true })
        #expect(await eventually { !FileManager.default.fileExists(atPath: kept.path) })
        #expect(center.progress[rig.package.scanId]?.fraction == 1)
        #expect(rig.store.load().first?.status.isReceived == true)
        #expect(rig.store.load().first?.wallName == "The Attic")
    }

    @Test func withMobileDataOffItWaitsForWiFi() async throws {
        let rig = try Rig(network: .cellular)
        let center = rig.center()

        rig.start(center)

        #expect(await eventually { center.waitingForNetwork.contains(rig.package.scanId) })
        #expect(rig.server.begins == 0)
        rig.network.set(.wifi)
        #expect(await eventually { center.record(rig.package.scanId)?.status.isReceived == true })
        #expect(center.waitingForNetwork.isEmpty)
    }

    @Test func withMobileDataOnItSendsOverMobileData() async throws {
        let rig = try Rig(network: .cellular)
        let center = rig.center()

        rig.start(center, cellular: true)

        #expect(await eventually { center.record(rig.package.scanId)?.status.isReceived == true })
        let request = try #require(rig.sender.requests.first)
        #expect(request.allowsCellularAccess)
    }

    @Test func withMobileDataOffEveryFileRequestStaysOffIt() async throws {
        let rig = try Rig()
        let center = rig.center()

        rig.start(center)

        #expect(await eventually { center.record(rig.package.scanId)?.status.isReceived == true })
        #expect(rig.sender.requests.allSatisfy { !$0.allowsCellularAccess && !$0.allowsExpensiveNetworkAccess })
    }

    @Test func noNetworkAtAllWaitsToo() async throws {
        let rig = try Rig(network: .none)
        let center = rig.center()

        rig.start(center, cellular: true)

        #expect(await eventually { center.waitingForNetwork.contains(rig.package.scanId) })
        rig.network.set(.cellular)
        #expect(await eventually { center.record(rig.package.scanId)?.status.isReceived == true })
    }

    @Test func aRefusalStopsTheUploadWithTheInstancesSentence() async throws {
        let rig = try Rig()
        rig.server.answerBegin(403, #"{"message":"Only the wall's owner, admins and moderators may upload scans."}"#)
        let center = rig.center()

        rig.start(center)

        #expect(await eventually {
            center.record(rig.package.scanId)?.status == .stopped(message: "Only the wall's owner, admins and moderators may upload scans.")
        })
        #expect(!center.isRunning(rig.package.scanId))
    }

    @Test func anInstanceThatNeedsANewerAppHoldsTheUpload() async throws {
        let rig = try Rig()
        rig.server.answerBegin(426, #"{"code":"client-update-required","permanent":false}"#)
        let center = rig.center()

        rig.start(center)

        #expect(await eventually { center.needsUpdate.contains(rig.package.scanId) && !center.isRunning(rig.package.scanId) })
        guard case .uploading = center.record(rig.package.scanId)?.status else {
            Issue.record("the upload was not kept: \(String(describing: center.record(rig.package.scanId)?.status))")
            return
        }
    }

    @Test func losingTheConnectionWaitsAndGoesOn() async throws {
        let rig = try Rig()
        // More failures than one run tries: the run ends as offline and the center runs it again.
        for _ in 0..<25 {
            rig.sender.script("mesh/arkit.ply", .noConnection)
        }
        let center = rig.center()

        rig.start(center)

        #expect(await eventually { center.record(rig.package.scanId)?.status.isReceived == true })
        #expect(rig.server.begins >= 3)
    }

    @Test func aPausedUploadStopsAndGoesOnWhereItStood() async throws {
        let rig = try Rig(pause: .seconds(2))
        let center = rig.center()
        rig.start(center)
        #expect(await eventually { !rig.sender.requests.isEmpty })

        center.pause(rig.package.scanId)

        #expect(center.record(rig.package.scanId)?.status == .stopped(message: "Paused."))
        #expect(!center.isRunning(rig.package.scanId))
        try await Task.sleep(for: .milliseconds(300))
        #expect(rig.server.commits == 0)

        center.resume(rig.package.scanId, client: rig.client, reader: rig.reader)

        #expect(await eventually(15) { center.record(rig.package.scanId)?.status.isReceived == true })
        #expect(rig.server.commits == 1)
    }

    @Test func aResumedUploadRunsToReceived() async throws {
        let rig = try Rig()
        rig.server.answerBegin(409, #"{"message":"Another upload of yours is open."}"#)
        let center = rig.center()
        rig.start(center)
        #expect(await eventually { center.record(rig.package.scanId)?.status == .stopped(message: "Another upload of yours is open.") })

        center.resume(rig.package.scanId, client: rig.client, reader: rig.reader)

        #expect(await eventually { center.record(rig.package.scanId)?.status.isReceived == true })
    }

    @Test func afterARelaunchItGoesOnOnlyWithItsInstancesClient() async throws {
        let rig = try Rig()
        let first = rig.center()
        rig.start(first, cellular: false)
        first.pause(rig.package.scanId)
        var records = rig.store.load()
        records[0].status = .uploading
        rig.store.save(records)

        let relaunched = rig.center()
        relaunched.reconcile(client: nil, reader: MarkReader())
        #expect(!relaunched.isRunning(rig.package.scanId))
        relaunched.reconcile(client: ScanUploadKit.client(rig.server.session, URL(string: "https://other.test")!), reader: rig.reader)
        #expect(!relaunched.isRunning(rig.package.scanId))
        relaunched.reconcile(client: rig.client, reader: rig.reader)

        #expect(await eventually { relaunched.record(rig.package.scanId)?.status.isReceived == true })
    }

    @Test func anUploadWhoseScanWasDeletedIsDropped() async throws {
        let rig = try Rig()
        let center = rig.center()
        rig.start(center)
        center.pause(rig.package.scanId)
        try FileManager.default.removeItem(at: rig.folder)

        center.reconcile(client: rig.client, reader: rig.reader)

        #expect(center.records.isEmpty)
        #expect(rig.store.load().isEmpty)
    }

    @Test func aChangedClientStopsEveryRunAndBackgroundTaskThenGoesOnWithTheNewOne() async throws {
        let rig = try Rig(pause: .seconds(2))
        let center = rig.center()
        rig.start(center)
        #expect(await eventually { !rig.sender.requests.isEmpty })

        await center.clientChanged(nil, reader: MarkReader())

        #expect(!center.isRunning(rig.package.scanId))
        #expect(rig.stopped.all == [nil])
        #expect(center.record(rig.package.scanId)?.status == .uploading)
        await center.clientChanged(rig.client, reader: rig.reader)
        #expect(center.isRunning(rig.package.scanId))
    }

    @Test func afterAChangedClientNothingStartsUntilTheOldTasksHaveStopped() async throws {
        let rig = try Rig(pause: .seconds(2))
        let gate = Gate()
        let center = rig.center(stopping: gate)
        rig.start(center)
        #expect(await eventually { !rig.sender.requests.isEmpty })

        let switching = Task { await center.clientChanged(rig.client, reader: rig.reader) }
        #expect(await eventually { rig.stopped.all.count == 1 })
        center.reconcile(client: rig.client, reader: rig.reader)
        let startedDuringTheStop = center.isRunning(rig.package.scanId)
        gate.open()
        await switching.value

        #expect(!startedDuringTheStop)
        #expect(center.isRunning(rig.package.scanId))
    }

    @Test func twoQuickChangesGoOnOnlyWithTheNewestClient() async throws {
        let rig = try Rig(pause: .seconds(2))
        let other = ScanUploadKit.client(rig.server.session, URL(string: "https://other.test")!)
        for (first, newest, runs) in [(rig.client, other, false), (other, rig.client, true)] {
            let gate = Gate()
            let center = rig.center(stopping: gate)
            rig.start(center)
            #expect(await eventually { center.isRunning(rig.package.scanId) })

            let toFirst = Task { await center.clientChanged(first, reader: rig.reader) }
            #expect(await eventually { rig.stopped.all.count % 2 == 1 })
            let toNewest = Task { await center.clientChanged(newest, reader: rig.reader) }
            #expect(await eventually { rig.stopped.all.count % 2 == 0 })
            gate.open()
            await toFirst.value
            await toNewest.value

            // With the older call ending the switch, the first pass would run under the stale client.
            #expect(center.isRunning(rig.package.scanId) == runs)
            center.forget(rig.package.scanId)
        }
    }

    @Test func aLaunchSignedOutStopsLeftoverTasksASignedInOneKeepsThem() async throws {
        let rig = try Rig()
        let center = rig.center()

        await center.start(client: nil, reader: MarkReader())
        #expect(rig.stopped.all == [nil])

        rig.start(center)
        center.pause(rig.package.scanId)
        center.resume(rig.package.scanId, client: rig.client, reader: rig.reader)
        await center.start(client: rig.client, reader: rig.reader)
        #expect(rig.stopped.all == [nil])
        #expect(await eventually { center.record(rig.package.scanId)?.status.isReceived == true })
        // Each launch first clears the chunk files an app kill left, keeping the uploading scans' folders.
        #expect(rig.swept.all.first == [])
        #expect(rig.swept.all.last?.contains(rig.package.scanId) == true)
    }

    @Test func anUploadStartedDuringTheLaunchSweepWaitsForIt() async throws {
        let rig = try Rig()
        let gate = Gate()
        let center = rig.center(sweeping: gate)

        let launching = Task { await center.start(client: rig.client, reader: rig.reader) }
        #expect(await eventually { rig.swept.all.count == 1 })
        rig.start(center)
        try await Task.sleep(for: .milliseconds(200))
        #expect(rig.server.begins == 0)

        gate.open()
        await launching.value
        #expect(await eventually { center.record(rig.package.scanId)?.status.isReceived == true })
    }

    @Test func aReceivedUploadStaysWhileItsScanIsOnTheDeviceAndGoesWithIt() async throws {
        let rig = try Rig()
        let received = ScanUploadRecord(
            scanId: UUID(), folderName: rig.folder.lastPathComponent, wallId: ScanUploadKit.wall, wallName: "Old",
            instance: "i", instanceHost: "x.test", allowsCellular: false, startedAt: .distantPast,
            status: .received(at: .now.addingTimeInterval(-90 * 24 * 60 * 60)))
        rig.store.save([received])
        let center = rig.center()

        center.reconcile(client: nil, reader: MarkReader())
        #expect(center.records.map(\.scanId) == [received.scanId])

        try FileManager.default.removeItem(at: rig.folder)
        center.reconcile(client: nil, reader: MarkReader())
        #expect(center.records.isEmpty)
        #expect(await eventually { rig.stoppedScans.all == [received.scanId] })
    }

    @Test func photosAreCopiedInBeforeTheUploadStarts() async throws {
        let rig = try Rig()
        let center = rig.center()
        let photo = FileManager.default.temporaryDirectory.appending(path: "p-\(UUID().uuidString).jpg")
        try Data([0xFF, 0xD8, 7]).write(to: photo)

        try await center.prepareAndStart(
            folder: rig.folder, scanId: rig.package.scanId, wallId: ScanUploadKit.wall, wallName: "The Attic",
            allowsCellular: false, photos: [ScanPhotoSource(url: photo, cell: PanelCell(col: 0, row: 0))], client: rig.client, reader: rig.reader)

        #expect(center.preparing.isEmpty)
        #expect(center.record(rig.package.scanId) != nil)
        // The upload reads the package with its photo (the fake instance here was made before it, so it does not ask).
        let manifest = try CaptureManifest.decoder().decode(
            CaptureManifest.self, from: Data(contentsOf: rig.folder.appending(path: "manifest.json")))
        let name = try #require(manifest.panelPhotos?.first?.file)
        #expect(manifest.panelPhotos == [ManifestPanelPhoto(file: name, col: 0, row: 0)])
        #expect(try ScanUploadPackage.read(rig.folder).files[name]?.bytes == 3)
    }

    /// "Start over" after the wall's photo draft was deleted: the scan's own photos stay.
    @Test func startingWithNoNewPhotosKeepsTheScansOwn() async throws {
        let rig = try Rig()
        let center = rig.center()
        let photo = FileManager.default.temporaryDirectory.appending(path: "p-\(UUID().uuidString).jpg")
        try Data([0xFF, 0xD8, 7]).write(to: photo)
        try ScanPhotoAdder.set([ScanPhotoSource(url: photo, cell: nil)], in: rig.folder)
        let before = try Data(contentsOf: rig.folder.appending(path: "manifest.json"))

        try await center.prepareAndStart(
            folder: rig.folder, scanId: rig.package.scanId, wallId: ScanUploadKit.wall, wallName: "The Attic",
            allowsCellular: false, photos: [], client: rig.client, reader: rig.reader)

        #expect(try Data(contentsOf: rig.folder.appending(path: "manifest.json")) == before)
        #expect(ScanPhotoAdder.listedCount(in: rig.folder) == 1)
    }

    @Test func aNewStartStopsTheBackgroundTasksOfTheRunBefore() async throws {
        let rig = try Rig()
        let center = rig.center()

        try await center.prepareAndStart(
            folder: rig.folder, scanId: rig.package.scanId, wallId: ScanUploadKit.wall, wallName: "The Attic",
            allowsCellular: false, photos: [], client: rig.client, reader: rig.reader)

        #expect(rig.stoppedScans.all.first == rig.package.scanId)
    }

    @Test func aScanDeletedWhileItsPhotosAreCopiedDoesNotStart() async throws {
        let rig = try Rig()
        let center = rig.center()
        try FileManager.default.removeItem(at: rig.folder)

        await #expect(throws: (any Error).self) {
            try await center.prepareAndStart(
                folder: rig.folder, scanId: rig.package.scanId, wallId: ScanUploadKit.wall, wallName: "The Attic",
                allowsCellular: false, photos: [], client: rig.client, reader: rig.reader)
        }
        #expect(center.record(rig.package.scanId) == nil)
        #expect(!FileManager.default.fileExists(atPath: rig.folder.path(percentEncoded: false)))
    }

    @Test func aBeginRefusedForAScanTheServerHasAsBeforeOffersANewScan() async throws {
        let rig = try Rig()
        rig.server.answerBegin(409, #"{"message":"This scan was received already; a changed package needs a new scanId."}"#)
        rig.server.markReceived()
        let center = rig.center()

        rig.start(center)

        #expect(await eventually { center.record(rig.package.scanId)?.serverHasOlderVersion == true })
        #expect(center.record(rig.package.scanId)?.status == .stopped(message: "This scan was received already; a changed package needs a new scanId."))
    }

    @Test func aRefusalForAnotherReasonOffersNoNewScan() async throws {
        let rig = try Rig()
        rig.server.answerBegin(409, #"{"message":"This wall holds 3 scans waiting for processing."}"#)
        let center = rig.center()

        rig.start(center)

        #expect(await eventually { center.record(rig.package.scanId)?.status == .stopped(message: "This wall holds 3 scans waiting for processing.") })
        try await Task.sleep(for: .milliseconds(200))
        #expect(center.record(rig.package.scanId)?.serverHasOlderVersion == nil)
    }

    @Test func aStartWhileTheUploadRunsIsIgnored() async throws {
        let rig = try Rig(pause: .seconds(2))
        let center = rig.center()
        rig.start(center)
        #expect(await eventually { !rig.sender.requests.isEmpty })
        let photo = FileManager.default.temporaryDirectory.appending(path: "p-\(UUID().uuidString).jpg")
        try Data([1]).write(to: photo)

        try await center.prepareAndStart(
            folder: rig.folder, scanId: rig.package.scanId, wallId: ScanUploadKit.wall, wallName: "The Attic",
            allowsCellular: false, photos: [ScanPhotoSource(url: photo, cell: nil)], client: rig.client, reader: rig.reader)

        #expect(try ScanUploadPackage.read(rig.folder).files.keys.allSatisfy { !$0.hasPrefix("photos/") })
    }

    @Test func aReceivedScanIsNotStartedAgain() async throws {
        let rig = try Rig()
        let center = rig.center()
        rig.start(center)
        #expect(await eventually { center.record(rig.package.scanId)?.status.isReceived == true })
        let begins = rig.server.begins

        rig.start(center)

        #expect(!center.isRunning(rig.package.scanId))
        #expect(rig.server.begins == begins)
    }
}

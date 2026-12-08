import Foundation
import Observation

/// Every scan upload of this iPhone: starts, pauses and resumes them, keeps them across launches, and shows their
/// progress. An upload waits for Wi-Fi unless its mobile data switch is on. It only runs with a client of its instance,
/// which exists once the app is open and unlocked: every file request is made then, its key already in it.
@MainActor
@Observable
final class ScanUploadCenter {
    private(set) var records: [ScanUploadRecord]
    private(set) var progress: [UUID: ScanUploadProgress] = [:]
    /// Uploads waiting for a network they may use (Wi-Fi, or any with mobile data allowed).
    private(set) var waitingForNetwork: Set<UUID> = []

    @ObservationIgnored let store: any ScanUploadStore
    @ObservationIgnored let network: any ScanNetworkWatching
    @ObservationIgnored let makeUploader: @Sendable (ScanUploadAPI, Bool) -> ScanUploader
    @ObservationIgnored let scansRoot: URL
    /// Stops the background tasks of an instance (`https://host[:port]`), or all of them.
    @ObservationIgnored let stopBackground: @Sendable (String?) async -> Void
    /// Set while a change of client stops the old runs and tasks: nothing starts until that is done, so no new task
    /// can be caught by the stop.
    @ObservationIgnored private(set) var isSwitching = false
    /// Counts the changes of client; only the newest one ends the switch, with the newest client.
    @ObservationIgnored private var switchGeneration = 0
    @ObservationIgnored private var newestClient: APIClient?
    /// Stops the background tasks of one scan (it was deleted or its upload forgotten).
    @ObservationIgnored let stopScan: @Sendable (UUID) async -> Void
    /// At launch: clears the chunk files an app kill left; every run waits for it (`sweeping`), so it sweeps none of theirs.
    @ObservationIgnored let sweepFiles: @Sendable (Set<UUID>) async -> Void
    @ObservationIgnored private(set) var sweeping: Task<Void, Never>?
    /// Scans whose panel photos are being copied in before their upload starts: nothing else starts or deletes them.
    private(set) var preparing: Set<UUID> = []
    /// How long a run waits after it lost the connection with a network still there, before it tries again.
    @ObservationIgnored var offlinePause = Duration.seconds(30)
    /// The running uploads; the token tells a run that ended from a newer one started meanwhile.
    @ObservationIgnored var runs: [UUID: (token: UUID, task: Task<Void, Never>)] = [:]

    init(
        store: any ScanUploadStore = FileScanUploadStore(), network: any ScanNetworkWatching = ScanNetworkWatcher(),
        scansRoot: URL = PackageStore.defaultRoot,
        stopBackground: @escaping @Sendable (String?) async -> Void = { await ScanBackgroundSender.shared.stopAll(origin: $0) },
        stopScan: @escaping @Sendable (UUID) async -> Void = { await ScanBackgroundSender.shared.stop(scanId: $0) },
        sweepFiles: @escaping @Sendable (Set<UUID>) async -> Void = { await ScanBackgroundSender.shared.sweep(uploading: $0) },
        makeUploader: @escaping @Sendable (ScanUploadAPI, Bool) -> ScanUploader = ScanUploadCenter.liveUploader
    ) {
        self.store = store
        self.network = network
        self.scansRoot = scansRoot
        self.stopBackground = stopBackground
        self.stopScan = stopScan
        self.sweepFiles = sweepFiles
        self.makeUploader = makeUploader
        records = store.load()
    }

    /// Starts uploading the scan in `folder` to a wall, or goes on with it.
    func start(folder: URL, scanId: UUID, wallId: UUID, wallName: String, allowsCellular: Bool, client: APIClient) {
        guard record(scanId)?.status.isReceived != true else {
            return
        }
        cancelRun(scanId)
        let record = ScanUploadRecord(
            scanId: scanId, folderName: folder.lastPathComponent, wallId: wallId, wallName: wallName,
            instance: WallCaches.partition(for: client.baseURL), instanceHost: client.baseURL.host() ?? "",
            allowsCellular: allowsCellular, startedAt: .now, status: .uploading)
        records.removeAll { $0.scanId == scanId }
        records.insert(record, at: 0)
        persist()
        launch(record, client: client)
    }

    /// Goes on with a stopped upload from where the instance stands.
    func resume(_ scanId: UUID, client: APIClient) {
        guard let index = records.firstIndex(where: { $0.scanId == scanId }), !records[index].status.isReceived,
              records[index].instance == WallCaches.partition(for: client.baseURL)
        else {
            return
        }
        cancelRun(scanId)
        records[index].status = .uploading
        persist()
        launch(records[index], client: client)
    }

    func pause(_ scanId: UUID) {
        guard let index = records.firstIndex(where: { $0.scanId == scanId }), records[index].status == .uploading else {
            return
        }
        ScanChunkChain.removeAll(scanId: scanId) // the session no longer starts a file's next chunk by itself
        cancelRun(scanId)
        records[index].status = .stopped(message: "Paused.")
        persist()
    }

    /// Switches mobile data for one upload; a running one starts again with the new rule.
    func setAllowsCellular(_ on: Bool, for scanId: UUID, client: APIClient?) {
        guard let index = records.firstIndex(where: { $0.scanId == scanId }) else {
            return
        }
        records[index].allowsCellular = on
        persist()
        if isRunning(scanId), let client {
            cancelRun(scanId)
            launch(records[index], client: client)
        }
    }

    /// Takes the upload off the list (its scan was deleted, or the reader is done with it).
    func forget(_ scanId: UUID) {
        cancelRun(scanId)
        let stopScan = stopScan
        Task { await stopScan(scanId) }
        ScanChunkFiles.removeAll(scanId: scanId)
        records.removeAll { $0.scanId == scanId }
        progress[scanId] = nil
        persist()
    }

    /// At launch and whenever the app comes back: uploads whose scan is gone are dropped; uploads of `client`'s
    /// instance that should be running and are not (the app was ended meanwhile) go on. Without a client (signed out,
    /// still locked) nothing runs; the others wait for their instance.
    func reconcile(client: APIClient?) {
        let gone = records.filter { !FileManager.default.fileExists(atPath: folder(of: $0).path(percentEncoded: false)) }
        // A received upload stays on the list as long as its scan is on the device (so it is never offered again); it
        // goes with the scan.
        gone.forEach { forget($0.scanId) }
        guard let client, !isSwitching else {
            return
        }
        let instance = WallCaches.partition(for: client.baseURL)
        for record in records where record.status == .uploading && record.instance == instance && !isRunning(record.scanId) {
            launch(record, client: client)
        }
    }

    /// The signed-in client changed (sign-out, another key, another instance): every run stops and every background
    /// task with it, since their requests carry the old key. Uploads of the new client's instance go on with it; the
    /// others wait until their instance is active again.
    /// Two quick changes (A to B, then B to C while B's stop still runs): only C's call ends the switch, and it goes on
    /// with C, never with B.
    func clientChanged(_ client: APIClient?) async {
        switchGeneration += 1
        let generation = switchGeneration
        newestClient = client
        isSwitching = true
        for scanId in Array(runs.keys) {
            cancelRun(scanId)
        }
        await stopBackground(nil)
        guard generation == switchGeneration else {
            return
        }
        isSwitching = false
        reconcile(client: newestClient)
    }

    /// At launch. Signed out, background tasks left from before carry a key that is no longer signed in: they stop.
    /// Signed in, running tasks are kept and taken over by the uploads that go on. First (no run starts meanwhile) the
    /// chunk files an app kill left go.
    func start(client: APIClient?) async {
        let (sweepFiles, uploading) = (sweepFiles, Set(records.filter { !$0.status.isReceived }.map(\.scanId)))
        let sweep = Task { await sweepFiles(uploading) }
        sweeping = sweep
        await sweep.value
        sweeping = nil
        guard client == nil else {
            reconcile(client: client)
            return
        }
        await clientChanged(nil)
    }

    /// Puts the chosen panel photos into the scan (off the main actor; none chosen leaves the scan's own), then starts
    /// its upload. While the photos are copied the scan is preparing: a second start is ignored and the list does not
    /// delete it.
    func prepareAndStart(
        folder: URL, scanId: UUID, wallId: UUID, wallName: String, allowsCellular: Bool, photos: [ScanPhotoSource],
        client: APIClient
    ) async throws {
        guard !preparing.contains(scanId), record(scanId).map({ $0.status != .uploading && !$0.status.isReceived }) ?? true else {
            return
        }
        preparing.insert(scanId)
        defer { preparing.remove(scanId) }
        // A background task of the run before (an old photo or piece) must not go on sending beside the new choice.
        await stopScan(scanId)
        try await Self.preparePhotos(photos, in: folder)
        guard FileManager.default.fileExists(atPath: folder.appending(path: CaptureManifest.fileName).path(percentEncoded: false)) else {
            throw ScanUploadError.package("This scan is no longer on this device.")
        }
        start(folder: folder, scanId: scanId, wallId: wallId, wallName: wallName, allowsCellular: allowsCellular, client: client)
    }

    func cancelRun(_ scanId: UUID) {
        runs.removeValue(forKey: scanId)?.task.cancel()
        waitingForNetwork.remove(scanId)
    }
}

extension ScanUploadCenter {
    func launch(_ record: ScanUploadRecord, client: APIClient) {
        let scanId = record.scanId
        let token = UUID()
        let task = Task { [weak self, sweep = sweeping] in
            await sweep?.value
            // Time to start the next chunk's task as the app goes to the background; the system sends it from there.
            let activity = BackgroundActivity(name: "scan-upload") {}
            await self?.drive(record, client: client)
            activity.end()
            if self?.runs[scanId]?.token == token {
                self?.runs[scanId] = nil
            }
            if self?.record(scanId) == nil { // taken off the list while its last chunk was cut out
                ScanChunkFiles.removeAll(scanId: scanId)
            }
        }
        runs[scanId] = (token, task)
    }

    /// Waits for a network the upload may use, runs it, and settles the record with how it ended. Losing the connection
    /// is not an end: it waits and runs again.
    private func drive(_ record: ScanUploadRecord, client: APIClient) async {
        let scanId = record.scanId
        var api = ScanUploadAPI(client: client, wallId: record.wallId)
        api.allowsCellular = record.allowsCellular
        let uploader = makeUploader(api, record.allowsCellular)
        while !Task.isCancelled {
            guard await waitForNetwork(scanId, allowsCellular: record.allowsCellular) else {
                return
            }
            do {
                let package = try ScanUploadPackage.read(folder(of: record))
                let state = try await uploader.run(package, report: reporter(for: scanId))
                progress[scanId] = ScanUploadProgress(phase: .received, sentBytes: state.totalBytes, totalBytes: state.totalBytes, filesLeft: 0)
                settle(scanId, .received(at: .now))
                ScanChunkFiles.removeAll(scanId: scanId)
                return
            } catch is CancellationError {
                return
            } catch let error as ScanUploadError where error.isRetryable {
                // No connection, or a busy instance, for longer than one run tries: wait, then run again.
                try? await Task.sleep(for: offlinePause)
            } catch let error as ScanUploadError {
                settle(scanId, .stopped(message: error.message))
                await checkOlderVersion(after: error, api: api, scanId: scanId)
                return
            } catch {
                settle(scanId, .stopped(message: error.localizedDescription))
                return
            }
        }
    }

    /// Returns once the network allows sending; false when the run was cancelled meanwhile.
    private func waitForNetwork(_ scanId: UUID, allowsCellular: Bool) async -> Bool {
        for await current in network.updates() {
            if current.allows(cellular: allowsCellular) {
                waitingForNetwork.remove(scanId)
                return !Task.isCancelled
            }
            waitingForNetwork.insert(scanId)
        }
        return false
    }

    private func reporter(for scanId: UUID) -> @Sendable (ScanUploadProgress) -> Void {
        let latest = LatestProgress()
        return { [weak self] progress in
            latest.set(progress)
            Task { @MainActor [weak self] in
                // An upload taken off the list, or settled as received, keeps no late report.
                guard let self, let current = latest.current, let record = self.record(scanId), !record.status.isReceived else {
                    return
                }
                self.progress[scanId] = current
            }
        }
    }

    /// A 409 at the begin may mean the instance received this scan already with its earlier manifest: then it can
    /// only go again as a new scan, which the sheet offers.
    private func checkOlderVersion(after error: ScanUploadError, api: ScanUploadAPI, scanId: UUID) async {
        guard case .refused(409, _, _) = error, (try? await api.state(scanId: scanId))?.isReceived == true,
              let index = records.firstIndex(where: { $0.scanId == scanId })
        else {
            return
        }
        records[index].serverHasOlderVersion = true
        persist()
    }

    private func settle(_ scanId: UUID, _ status: ScanUploadStatus) {
        guard let index = records.firstIndex(where: { $0.scanId == scanId }) else {
            return
        }
        records[index].status = status
        persist()
    }
}

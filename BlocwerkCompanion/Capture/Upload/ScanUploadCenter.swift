import Foundation
import Observation

/// Every scan upload of this iPhone: starts, pauses and resumes them, keeps them across launches, and shows their
/// progress. An upload waits for Wi-Fi unless its mobile data switch is on. It only runs with a client of its instance,
/// which exists once the app is open and unlocked: every file request is made then, its key already in it. It only runs for
/// the person who started it: signed out it stops, keeps everything, and goes on when they are back.
@MainActor
@Observable
final class ScanUploadCenter {
    internal(set) var records: [ScanUploadRecord]
    internal(set) var progress: [UUID: ScanUploadProgress] = [:]
    /// Uploads waiting for a network they may use (Wi-Fi, or any with mobile data allowed).
    internal(set) var waitingForNetwork: Set<UUID> = []
    /// Uploads held because the instance no longer takes this app's version. Not kept: the updated app just goes on.
    internal(set) var needsUpdate: Set<UUID> = []

    @ObservationIgnored let store: any ScanUploadStore
    @ObservationIgnored let network: any ScanNetworkWatching
    @ObservationIgnored let makeUploader: @Sendable (ScanUploadAPI, Bool) -> ScanUploader
    @ObservationIgnored let scansRoot: URL
    @ObservationIgnored let owners: ScanOwners
    /// Stops the background tasks of an instance (`https://host[:port]`), or all of them.
    @ObservationIgnored let stopBackground: @Sendable (String?) async -> Void
    /// Set while a change of client stops the old runs and tasks: nothing starts until that is done, so no new task
    /// can be caught by the stop.
    @ObservationIgnored private(set) var isSwitching = false
    /// Counts the changes of client; only the newest one ends the switch, with the newest client.
    @ObservationIgnored private var switchGeneration = 0
    @ObservationIgnored private var newestClient: APIClient?
    @ObservationIgnored private var newestReader = MarkReader()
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
        scansRoot: URL = PackageStore.defaultRoot, owners: ScanOwners = .app,
        stopBackground: @escaping @Sendable (String?) async -> Void = { await ScanBackgroundSender.shared.stopAll(origin: $0) },
        stopScan: @escaping @Sendable (UUID) async -> Void = { await ScanBackgroundSender.shared.stop(scanId: $0) },
        sweepFiles: @escaping @Sendable (Set<UUID>) async -> Void = { await ScanBackgroundSender.shared.sweep(uploading: $0) },
        makeUploader: @escaping @Sendable (ScanUploadAPI, Bool) -> ScanUploader = ScanUploadCenter.liveUploader
    ) {
        self.store = store
        self.network = network
        self.scansRoot = scansRoot
        self.owners = owners
        self.stopBackground = stopBackground
        self.stopScan = stopScan
        self.sweepFiles = sweepFiles
        self.makeUploader = makeUploader
        records = store.load()
    }

    /// Starts uploading the scan in `folder` to a wall, or goes on with it. `client` signs with `reader`'s key.
    func start(
        folder: URL, scanId: UUID, wallId: UUID, wallName: String, allowsCellular: Bool, client: APIClient, reader: MarkReader
    ) {
        guard mayStart(folder, scanId: scanId, client: client, reader: reader) else {
            return
        }
        cancelRun(scanId)
        var record = ScanUploadRecord(
            scanId: scanId, folderName: folder.lastPathComponent, wallId: wallId, wallName: wallName,
            instance: WallCaches.partition(for: client.baseURL), instanceHost: client.baseURL.host() ?? "",
            allowsCellular: allowsCellular, startedAt: .now, status: .uploading)
        record.setOwner(reader)
        owners.set(ScanOwner(reader, instance: record.instance, host: record.instanceHost), for: record.folderName)
        records.removeAll { $0.scanId == scanId }
        records.insert(record, at: 0)
        persist()
        // While a change of client runs, its end starts it, if this reader is still the one signed in.
        if !isSwitching {
            launch(record, client: client)
        }
    }

    /// Not received yet, and neither another person's nor kept for another instance.
    private func mayStart(_ folder: URL, scanId: UUID, client: APIClient, reader: MarkReader) -> Bool {
        let record = record(scanId)
        return record?.status.isReceived != true && ScanAccess.of(
            owner: owners.all()[folder.lastPathComponent], record: record, reader: reader,
            instance: WallCaches.partition(for: client.baseURL)).isUsable
    }

    /// Goes on with a stopped upload from where the instance stands. One without an owner (from an older version) becomes
    /// `reader`'s: they were asked.
    func resume(_ scanId: UUID, client: APIClient, reader: MarkReader) {
        guard let index = records.firstIndex(where: { $0.scanId == scanId }), !records[index].status.isReceived,
              records[index].instance == WallCaches.partition(for: client.baseURL), reader.isKnown,
              reader.ownership(of: records[index]) != .someoneElses
        else {
            return
        }
        records[index].setOwner(reader)
        owners.set(
            ScanOwner(reader, instance: records[index].instance, host: records[index].instanceHost), for: records[index].folderName)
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

    /// At launch and whenever the app comes back: uploads whose scan is gone are dropped; `reader`'s uploads to `client`'s
    /// instance that should be running and are not (the app was ended meanwhile) go on. Without a client (signed out,
    /// still locked) nothing runs; the others wait for their instance.
    func reconcile(client: APIClient?, reader: MarkReader) {
        let gone = records.filter { !FileManager.default.fileExists(atPath: folder(of: $0).path(percentEncoded: false)) }
        // A received upload stays on the list as long as its scan is on the device (so it is never offered again); it
        // goes with the scan.
        gone.forEach { forget($0.scanId) }
        guard let client, !isSwitching else {
            return
        }
        let instance = WallCaches.partition(for: client.baseURL)
        for record in records
        where record.status == .uploading && record.instance == instance && reader.owns(record) && !isRunning(record.scanId) {
            launch(record, client: client)
        }
    }

    /// The signed-in client changed (sign-out, another key, another instance): every run stops and every background
    /// task with it, since their requests carry the old key. The new reader's own uploads to that instance go on
    /// with it; the others wait until their person is signed in there again.
    /// Two quick changes (A to B, then B to C while B's stop still runs): only C's call ends the switch, and it goes on
    /// with C, never with B.
    func clientChanged(_ client: APIClient?, reader: MarkReader) async {
        switchGeneration += 1
        let generation = switchGeneration
        newestClient = client
        newestReader = reader
        isSwitching = true
        for scanId in Array(runs.keys) {
            cancelRun(scanId)
        }
        await stopBackground(nil)
        guard generation == switchGeneration else {
            return
        }
        isSwitching = false
        reconcile(client: newestClient, reader: newestReader)
    }

    /// At launch. Signed out, background tasks left from before carry a key that is no longer signed in: they stop.
    /// Signed in, running tasks are kept and taken over by the uploads that go on. First (no run starts meanwhile) the
    /// chunk files an app kill left go.
    func start(client: APIClient?, reader: MarkReader) async {
        let (sweepFiles, uploading) = (sweepFiles, Set(records.filter { !$0.status.isReceived }.map(\.scanId)))
        let sweep = Task { await sweepFiles(uploading) }
        sweeping = sweep
        await sweep.value
        sweeping = nil
        guard client == nil else {
            reconcile(client: client, reader: reader)
            return
        }
        await clientChanged(nil, reader: MarkReader())
    }

    /// The instance has said who `reader` is, or they have a new key: their uploads and scans carry both from now on, and
    /// those that were not known as theirs before go on.
    func signIn(_ reader: MarkReader, client: APIClient?) {
        guard let client else {
            return
        }
        let instance = WallCaches.partition(for: client.baseURL)
        if isSwitching {
            newestReader = reader
        }
        if reader.accountId != nil {
            for index in records.indices where records[index].instance == instance && reader.owns(records[index]) {
                records[index].setOwner(reader)
            }
            persist()
            owners.signIn(reader, instance: instance)
        }
        reconcile(client: client, reader: reader)
    }

    /// Puts the chosen panel photos into the scan (off the main actor; none chosen leaves the scan's own), then starts
    /// its upload. While the photos are copied the scan is preparing: a second start is ignored and the list does not
    /// delete it.
    func prepareAndStart(
        folder: URL, scanId: UUID, wallId: UUID, wallName: String, allowsCellular: Bool, photos: [ScanPhotoSource],
        client: APIClient, reader: MarkReader
    ) async throws {
        guard !preparing.contains(scanId), record(scanId)?.status != .uploading,
              mayStart(folder, scanId: scanId, client: client, reader: reader)
        else {
            return
        }
        let generation = switchGeneration
        // Before their photos are in it: the scan is theirs from here on.
        owners.set(
            ScanOwner(reader, instance: WallCaches.partition(for: client.baseURL), host: client.baseURL.host()), for: folder.lastPathComponent)
        preparing.insert(scanId)
        defer { preparing.remove(scanId) }
        // A background task of the run before (an old photo or piece) must not go on sending beside the new choice.
        await stopScan(scanId)
        await PackageRecovery.mendBeforeUpload(folder)
        try await Self.preparePhotos(photos, in: folder)
        guard FileManager.default.fileExists(atPath: folder.appending(path: CaptureManifest.fileName).path(percentEncoded: false)) else {
            throw ScanUploadError.package("This scan is no longer on this device.")
        }
        start(
            folder: folder, scanId: scanId, wallId: wallId, wallName: wallName, allowsCellular: allowsCellular, client: client,
            reader: reader)
        // They signed out while the photos were copied: it waits for them like any other upload of theirs.
        if generation != switchGeneration, reader.keyTag != newestReader.keyTag {
            cancelRun(scanId)
            reconcile(client: newestClient, reader: newestReader)
        }
    }

    func cancelRun(_ scanId: UUID) {
        runs.removeValue(forKey: scanId)?.task.cancel()
        waitingForNetwork.remove(scanId)
    }
}

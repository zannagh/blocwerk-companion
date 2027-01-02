import Observation
import RealityKit
import UIKit

/// The saved scans and the line of those to compute, one after the other.
@MainActor
@Observable
final class HoldScanLibrary {
    static let shared = HoldScanLibrary()

    struct Progress: Equatable {
        var id: UUID
        var step: HoldStepTime.Step
        var fraction: Double
    }

    typealias Compute = @MainActor (
        HoldScanItem, @escaping @Sendable (HoldStepTime.Step, Double) -> Void
    ) async throws -> (result: HoldScanResult, times: [HoldStepTime])

    static let endedTheApp = "The app ended while it computed this model. The pictures are kept. "
        + "It is not tried again by itself, only when you ask for it."

    private(set) var items: [HoldScanItem] = []
    private(set) var waiting: [UUID] = []
    private(set) var progress: Progress?
    var errorMessage: String?

    @ObservationIgnored let store: HoldScanStore
    @ObservationIgnored private let compute: Compute
    @ObservationIgnored private let freeSpace: () -> Int64?
    @ObservationIgnored private var work: Task<Void, Never>?
    /// See `closeOlderModels`.
    @ObservationIgnored var closingWork: Task<Void, Never>?
    /// Puts a closed model in the place of the open one; tests end it in the middle.
    @ObservationIgnored var replaceFile: (_ file: URL, _ aside: URL) throws -> Void = { file, aside in
        _ = try FileManager.default.replaceItemAt(file, withItemAt: aside)
    }
    /// How often all scans were read from disk.
    @ObservationIgnored private(set) var timesRead = 0
    /// Whether the app was in the background since the running computation began: iOS stops it there.
    @ObservationIgnored private var wasHidden = false
    @ObservationIgnored private var isHidden = false

    init(
        store: HoldScanStore = HoldScanStore(), freeSpace: @escaping () -> Int64? = { FreeSpace.available() },
        compute: @escaping Compute = HoldScanLibrary.reconstruct
    ) {
        self.store = store
        self.freeSpace = freeSpace
        self.compute = compute
        NotificationCenter.default.addObserver(
            forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.appWasHidden() }
        }
        NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.appIsBack() }
        }
        reload()
    }

    var isComputing: Bool { progress != nil || !waiting.isEmpty }

    /// False in the simulator and on an iPhone without the LiDAR scanner.
    static var isSupported: Bool { PhotogrammetrySession.isSupported }

    var canComputeAny: Bool { Self.isSupported && !uncomputed.isEmpty }

    /// With those that failed: a second try may work, for example with more free space.
    private var uncomputed: [HoldScanItem] {
        items.filter { $0.canCompute && !$0.hasModel && !waiting.contains($0.id) && progress?.id != $0.id }
    }

    func reload() {
        timesRead += 1
        items = store.items()
    }

    func item(_ id: UUID) -> HoldScanItem? {
        items.first { $0.id == id }
    }

    func create(_ way: HoldScanWay) -> HoldScanItem? {
        do {
            return try store.create(
                way: way, device: CaptureDevice.current.model, system: UIDevice.current.systemVersion)
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    func delete(_ item: HoldScanItem) {
        waiting.removeAll { $0 == item.id }
        saveLine()
        do {
            try store.delete(item)
        } catch {
            errorMessage = error.localizedDescription
        }
        reload()
    }

    /// Oldest first, in the order they were taken.
    func computeAll() {
        compute(uncomputed.reversed().map(\.id))
    }

    func compute(_ ids: [UUID]) {
        waiting += ids.filter { !waiting.contains($0) && progress?.id != $0 && item($0)?.record.picturesAway == nil }
        saveLine()
        if work == nil {
            startWork()
        }
    }

    /// Takes up the line of an app that ended.
    func resume() {
        guard work == nil, waiting.isEmpty else {
            return
        }
        let line = store.readLine()
        if let id = line.running, let item = item(id) {
            // It may be what ended the app, and it only saves time.
            try? FileManager.default.removeItem(at: item.folder.checkpoint)
            note(Self.endedTheApp, on: item)
        }
        let ids = line.waiting.filter { item($0)?.canCompute == true }
        if ids.isEmpty {
            saveLine()
        } else {
            compute(ids)
        }
    }

    private func saveLine() {
        guard let running = progress?.id else {
            store.write(HoldScanLine(waiting: waiting))
            return
        }
        // In the background iOS may end the app at any time, which is not the computation's fault.
        store.write(
            isHidden
                ? HoldScanLine(waiting: [running] + waiting) : HoldScanLine(waiting: waiting, running: running))
    }

    /// Says why there is no new model and leaves the scan as it was.
    private func note(_ problem: String, on item: HoldScanItem) {
        var record = item.record
        record.problem = problem
        save(withCurrentLinks(record), in: item.folder)
    }

    func save(_ record: HoldScanRecord, in folder: HoldScanFolder) {
        do {
            try folder.write(record)
        } catch {
            errorMessage = error.localizedDescription
        }
        reload()
    }

    /// Saves one scan without reading all of them again.
    func keep(_ record: HoldScanRecord, in folder: HoldScanFolder) -> Bool {
        do {
            try folder.write(record)
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
        if let index = items.firstIndex(where: { $0.id == record.id }) {
            items[index].record = record
        }
        return true
    }

    private func startWork() {
        work = Task {
            // A locked iPhone stops the computation.
            UIApplication.shared.isIdleTimerDisabled = true
            while !waiting.isEmpty, !Task.isCancelled {
                await untilVisible()
                if !waiting.isEmpty, !Task.isCancelled {
                    await computeOne(waiting.removeFirst())
                }
            }
            UIApplication.shared.isIdleTimerDisabled = false
            work = nil
            // Asked for after a stop, while the stopped one was still ending.
            if !waiting.isEmpty {
                startWork()
            }
        }
    }

    private func untilVisible() async {
        while UIApplication.shared.applicationState == .background, !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(500))
        }
    }

    func appWasHidden() {
        wasHidden = true
        isHidden = true
        saveLine()
    }

    /// In front again, an end of the app counts as the computation's fault again.
    func appIsBack() {
        guard isHidden else {
            return
        }
        isHidden = false
        if progress != nil {
            saveLine()
        }
    }

    func stop() {
        waiting = []
        store.write(HoldScanLine())
        work?.cancel()
    }

    private func computeOne(_ id: UUID) async {
        guard var item = item(id) else {
            return
        }
        if let problem = HoldScanStore.missingRoom(for: "Computing a model", free: freeSpace()) {
            waiting = []
            saveLine()
            note(problem, on: item)
            errorMessage = problem
            return
        }
        progress = Progress(id: id, step: .place, fraction: 0)
        wasHidden = false
        saveLine()
        item.record.problem = nil
        let meter = MemoryMeter()
        // Saved before: when iOS ends the app for its memory, this still tells how much it had.
        item.record.memory = HoldScanMemory(allowed: meter.allowed)
        save(withCurrentLinks(item.record), in: item.folder)
        do {
            let (result, times) = try await compute(item) { [weak self] step, fraction in
                Task { @MainActor in
                    self?.show(step, fraction, of: id)
                }
            }
            for time in times {
                item.record.times.set(time.step, seconds: time.seconds)
            }
            item.record.result = result
            item.record.state = .computed
            // Only of use for this computation, and large.
            try? FileManager.default.removeItem(at: item.folder.checkpoint)
        } catch where Task.isCancelled || error is CancellationError || wasHidden {
            // Not a failure: the scan stays as it was. After the background it is the next one again.
            if wasHidden, !Task.isCancelled {
                waiting.insert(id, at: 0)
            }
        } catch where item.hasModel && FileManager.default.fileExists(atPath: item.folder.model.path) {
            item.record.problem = "Computing again did not work, the earlier model is kept. \(error.localizedDescription)"
        } catch {
            item.record.state = .failed(error.localizedDescription)
        }
        item.record.memory = await meter.finish()
        progress = nil
        saveLine()
        save(withCurrentLinks(item.record), in: item.folder)
    }

    /// The computation itself. A closure stands for it in tests: the simulator cannot compute.
    static let reconstruct: Compute = { item, progress in
        let folder = item.folder
        if item.record.way.usesAppleCapture {
            try FileManager.default.createDirectory(at: folder.checkpoint, withIntermediateDirectories: true)
        }
        let reconstruction = HoldReconstruction(
            folder: folder, record: item.record, uncut: folder.uncut, model: folder.model,
            wholeModel: folder.wholeModel, checkpoint: folder.checkpoint)
        return try await reconstruction.run(progress: progress)
    }

    private func show(_ step: HoldStepTime.Step, _ fraction: Double, of id: UUID) {
        if progress?.id == id {
            progress = Progress(id: id, step: step, fraction: fraction)
        }
    }
}

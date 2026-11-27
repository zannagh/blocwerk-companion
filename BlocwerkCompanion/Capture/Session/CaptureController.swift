import ARKit
import Observation
import UIKit

/// Owns the AR session and the recording state shown on the capture screen.
@MainActor
@Observable
final class CaptureController {
    let session = ARSession()

    private(set) var phase = CapturePhase.idle
    private(set) var stats = RecordingStats()
    private(set) var trackingHint: String?
    private(set) var errorMessage: String?
    private(set) var lockWarning: String?
    private(set) var thermal = ThermalPolicy(ProcessInfo.processInfo.thermalState)
    private(set) var lastPackage: URL?
    private(set) var storage: StorageStatus?

    @ObservationIgnored private let processor = FrameProcessor()
    @ObservationIgnored private let cameraLock = CameraLock()
    @ObservationIgnored private var recorder: CaptureRecorder?
    @ObservationIgnored private var sessionRequest = 0
    @ObservationIgnored private var limitWatch: Task<Void, Never>?
    @ObservationIgnored private let limits = CaptureLimits()

    init() {
        session.delegateQueue = processor.queue
        session.delegate = processor
        observeEvents()
        observeThermalState()
    }

    func startSession() {
        sessionRequest += 1
        errorMessage = nil
        session.run(CaptureConfiguration.make(), options: [.resetTracking, .resetSceneReconstruction])
        UIApplication.shared.isIdleTimerDisabled = true
        refreshStorage(elapsed: 0)
    }

    /// Ends any recording first: a restarted session has a new world origin.
    func pauseSession() async {
        sessionRequest += 1
        let request = sessionRequest
        await stopRecording()
        // The screen may have come back while the recording was being closed.
        guard request == sessionRequest else {
            return
        }
        session.pause()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func startRecording() {
        guard phase == .idle, thermal != .stop else {
            return
        }
        let free = refreshStorage(elapsed: 0) ?? 0
        guard limits.canStart(freeBytes: free) else {
            let needed = limits.bytesToStart.formatted(.byteCount(style: .file))
            errorMessage = "Recording needs \(needed) of free space. Delete captures or other data first."
            return
        }
        // Before the lock: with autofocus on, ARKit would keep moving the lens.
        session.run(CaptureConfiguration.make(autoFocus: false))
        let manifest = CaptureManifest(scanId: UUID(), startedAt: Date(), device: .current)
        let lock = cameraLock.lock()
        lockWarning = lock?.isFullyLocked == true ? nil : "The camera settings could not all be locked."
        let recorder = CaptureRecorder(
            root: PackageStore.defaultRoot, manifest: manifest,
            firstSegment: SegmentPlan(worldFrame: 0, cameraLock: lock))
        self.recorder = recorder
        stats = RecordingStats()
        lastPackage = nil
        errorMessage = nil
        phase = .recording
        processor.start(recorder)
        watchLimits()
    }

    func stopRecording() async {
        guard phase == .recording, let recorder else {
            return
        }
        phase = .finishing
        limitWatch?.cancel()
        let anchors = MeshAnchors(session.currentFrame?.anchors ?? [])
        let closing = Task {
            await processor.stop()
            releaseCamera()
            return try await recorder.finish(mesh: await Self.meshSnapshot(anchors))
        }
        // Closing must also finish when the app is going to the background. If iOS runs out of
        // patience, cancelling skips the hashing and the package is saved as incomplete.
        let background = BackgroundActivity(name: "Close recording") { closing.cancel() }
        defer { background.end() }
        do {
            stats = try await closing.value
        } catch {
            // Keep the first message: it names the cause if recording had already failed.
            errorMessage = errorMessage ?? "The recording could not be closed: \(error.localizedDescription)"
            stats = await recorder.stats
        }
        lastPackage = stats.frameCount > 0 ? recorder.directory : nil
        lockWarning = nil
        self.recorder = nil
        phase = .idle
        refreshStorage(elapsed: 0)
    }

    /// The ARKit mesh at the end of the recording, in the recording's world frame.
    @concurrent
    private static func meshSnapshot(_ anchors: MeshAnchors) async -> MeshSnapshot {
        ARMeshExtractor.snapshot(of: anchors.anchors, worldFrame: 0)
    }

    private func releaseCamera() {
        cameraLock.unlock()
        // No reset options: the world origin and the mesh stay.
        session.run(CaptureConfiguration.make())
    }

    private func watchLimits() {
        let clock = ContinuousClock()
        let start = clock.now
        limitWatch = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                let elapsed = (clock.now - start) / .seconds(1)
                await self?.enforceLimits(elapsed: elapsed)
            }
        }
    }

    private func enforceLimits(elapsed: TimeInterval) async {
        guard phase == .recording, !Task.isCancelled else {
            return
        }
        let free = refreshStorage(elapsed: elapsed)
        if let reason = limits.stopReason(freeBytes: free, elapsed: elapsed) {
            errorMessage = reason.message
            await stopRecording()
        }
    }

    @discardableResult
    private func refreshStorage(elapsed: TimeInterval) -> Int64? {
        let free = FreeSpace.available()
        storage = free.map {
            StorageStatus(
                freeBytes: $0,
                remainingDuration: limits.remainingDuration(freeBytes: $0, elapsed: elapsed),
                canStart: limits.canStart(freeBytes: $0))
        }
        return free
    }

    private func observeEvents() {
        let events = processor.events
        Task { [weak self] in
            for await event in events {
                await self?.handle(event)
            }
        }
    }

    private func handle(_ event: CaptureEvent) async {
        switch event {
        case .recorded(let latest):
            // A late event of a finished recording must not overwrite its final numbers.
            if phase == .recording, latest.frameCount > stats.frameCount {
                stats = latest
            }
        case .trackingChanged(let hint):
            trackingHint = hint
        case .recordingFailed(let message):
            errorMessage = "Recording stopped: \(message)"
            await stopRecording()
        case .interrupted:
            await stopRecording()
        case .sessionFailed(let message):
            errorMessage = message
            await stopRecording()
        }
    }

    private func observeThermalState() {
        let name = ProcessInfo.thermalStateDidChangeNotification
        Task { [weak self] in
            for await _ in NotificationCenter.default.notifications(named: name).map({ _ in () }) {
                await self?.updateThermalState()
            }
        }
    }

    private func updateThermalState() async {
        thermal = ThermalPolicy(ProcessInfo.processInfo.thermalState)
        if thermal == .stop, phase == .recording {
            errorMessage = ThermalPolicy.stopMessage
            await stopRecording()
        }
    }
}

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

    @ObservationIgnored private let processor = FrameProcessor()
    @ObservationIgnored private let cameraLock = CameraLock()
    @ObservationIgnored private var recorder: CaptureRecorder?
    @ObservationIgnored private var sessionRequest = 0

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
        var manifest = CaptureManifest(scanId: UUID(), startedAt: Date(), device: .current)
        manifest.cameraLock = cameraLock.lock()
        lockWarning = manifest.cameraLock?.isFullyLocked == true
            ? nil : "The camera settings could not all be locked."
        let recorder = CaptureRecorder(root: PackageStore.defaultRoot, manifest: manifest)
        self.recorder = recorder
        stats = RecordingStats()
        lastPackage = nil
        errorMessage = nil
        phase = .recording
        processor.start(recorder)
    }

    func stopRecording() async {
        guard phase == .recording, let recorder else {
            return
        }
        phase = .finishing
        // Closing the video must also finish when the app is going to the background.
        let background = UIApplication.shared.beginBackgroundTask()
        defer { UIApplication.shared.endBackgroundTask(background) }
        await processor.stop()
        cameraLock.unlock()
        do {
            stats = try await recorder.finish()
            lastPackage = stats.frameCount > 0 ? recorder.directory : nil
        } catch {
            // Keep the first message: it names the cause if recording had already failed.
            errorMessage = errorMessage ?? "The recording could not be closed: \(error.localizedDescription)"
        }
        lockWarning = nil
        self.recorder = nil
        phase = .idle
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
        if thermal == .stop {
            await stopRecording()
        }
    }
}

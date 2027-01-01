import Foundation
import UIKit

extension CaptureController {
    func watchLimits() {
        limitWatch?.cancel()
        limitWatch = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                await self?.enforceLimits()
            }
        }
    }

    /// Recorded time counts over all segments.
    private func enforceLimits() async {
        guard step == .recording, !Task.isCancelled else {
            return
        }
        // At most a second of the raw logs is lost if the app is killed mid-recording.
        raw?.flushSoon()
        if stats.duration < ExposurePolicy.lowLightWindow {
            noteLowLight()
        }
        let free = refreshStorage()
        if let reason = limits.stopReason(freeBytes: free, elapsed: stats.duration) {
            // Without the free space itself: the log is uploaded, and that number is not to leave the iPhone.
            log("limitReached", ["message": reason.message])
            errorMessage = reason.message
            await finishRecording()
        }
    }

    @discardableResult
    func refreshStorage() -> Int64? {
        let free = FreeSpace.available()
        storage = free.map {
            StorageStatus(
                freeBytes: $0,
                canStart: limits.canStart(freeBytes: $0),
                note: limits.note(freeBytes: $0, stats: stats))
        }
        return free
    }

    func observeEvents() {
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
            // A late event of a closed segment must not overwrite its final numbers.
            if step == .recording, latest.frameCount > stats.frameCount {
                stats = latest
            }
        case .trackingChanged(let hint, let status):
            trackingHint = hint
            trackingChanged(to: status)
        case .coverage(let update):
            coverage = update.display
            hints = step == .recording ? update.hints : []
            isMovingTooFast = step == .recording && update.isMovingTooFast
            target = step == .recording ? update.target : nil
            if step == .recording {
                for (name, fields) in guidanceLog.changes(update) {
                    log(name, fields)
                }
            }
            if let geometry = update.overlay {
                overlay = geometry
                overlayVersion += 1
            }
        case .recordingFailed(let error):
            log("recordingFailed", RecordingError.logFields(of: error))
            errorMessage = "Recording stopped: \(error.localizedDescription)"
            await finishRecording()
        case .videoBroke(let failure):
            log("videoBroke", RecordingError.logFields(of: RecordingError.videoFailed(failure)))
            note = "The video broke off for a moment. The recording goes on: film the last few seconds again."
        case .interrupted:
            await pauseRecording()
        case .interruptionEnded:
            // ARKit looks for the old origin itself; give it the same 20 s.
            if step == .paused {
                watchRelocalization()
            }
        case .sessionFailed(let message):
            errorMessage = message
            await finishRecording()
        }
    }

    func observeThermalState() {
        let name = ProcessInfo.thermalStateDidChangeNotification
        Task { [weak self] in
            for await _ in NotificationCenter.default.notifications(named: name).map({ _ in () }) {
                await self?.updateThermalState()
            }
        }
    }

    /// Hot: the segment is paused, so what was recorded is safe and can be finished or resumed.
    func observeMemoryWarnings() {
        let name = UIApplication.didReceiveMemoryWarningNotification
        Task { [weak self] in
            for await _ in NotificationCenter.default.notifications(named: name).map({ _ in () }) {
                self?.log("memoryWarning")
                self?.raw?.flushSoon()
            }
        }
    }

    private func updateThermalState() async {
        let state = ProcessInfo.processInfo.thermalState
        log("thermalState", ["state": state.rawValue, "names": "0 nominal, 1 fair, 2 serious, 3 critical"])
        raw?.flushSoon()
        thermal = ThermalPolicy(state)
        if thermal == .stop, step == .recording {
            errorMessage = ThermalPolicy.stopMessage
            await pauseRecording()
        }
    }
}

import ARKit
import Observation
import UIKit

/// Owns the AR session and drives the capture flow on the phone: recording in segments,
/// coverage and the summary. There is nothing to set up before recording.
@MainActor
@Observable
final class CaptureController: CaptureDriving {
    let session = ARSession()
    let isMock = false
    let mockSceneTitle: String? = nil

    var step = CaptureStep.ready
    var coverage = CoverageDisplay()
    /// The mesh coloured by coverage, rebuilt about once a second.
    var overlay: [OverlayChunk] = []
    var overlayVersion = 0
    var hints: [CaptureHint] = []
    var isMovingTooFast = false
    var target: HintTarget?
    var stats = RecordingStats()
    var storage: StorageStatus?
    var result: CaptureResult?
    var errorMessage: String?
    var lockWarning: String?
    var trackingHint: String?
    /// The one-time low-light note, until the climber closes it.
    var note: String?
    /// The low-light note was shown in this capture already.
    @ObservationIgnored var lowLightNoted = false
    var tracking = TrackingStatus.notAvailable
    var thermal = ThermalPolicy(ProcessInfo.processInfo.thermalState)
    /// True while ARKit looks for the origin of the earlier segments.
    var isRelocalizing = false
    /// True while a segment's video is being closed.
    var isClosingSegment = false

    @ObservationIgnored let processor = FrameProcessor()
    @ObservationIgnored let limits = CaptureLimits()
    @ObservationIgnored var recorder: CaptureRecorder?
    /// Whose the next recording is; nil while nobody is signed in.
    @ObservationIgnored var scanOwner: ScanOwner?
    @ObservationIgnored var sessionRequest = 0
    @ObservationIgnored var limitWatch: Task<Void, Never>?
    @ObservationIgnored var relocalizationWatch: Task<Void, Never>?
    /// ARKit reported relocalising since the watch started.
    @ObservationIgnored var sawRelocalizing = false
    /// Counts world origins: it rises whenever the session starts over without the old one.
    @ObservationIgnored var worldFrame = 0
    /// `worldFrame` when the open package started; segment frames are counted from it.
    @ObservationIgnored var packageWorldFrame = 0
    @ObservationIgnored var worldMap: ARWorldMap?
    /// The package's mesh across pauses and restarts, per anchor.
    @ObservationIgnored var meshArchive = MeshArchive()
    /// The open package's raw streams (IMU, event log, mesh anchor log).
    @ObservationIgnored var raw: RawCapture?
    /// Stage, hint and "Slower" changes for the event log.
    @ObservationIgnored var guidanceLog = GuidanceLog()

    var notices: [String] {
        [errorMessage, lockWarning, thermal.warning, trackingHint].compactMap(\.self)
    }

    var canRecord: Bool {
        // Limited tracking (few features, fast motion) does not block: the frames say so.
        guard tracking != .notAvailable, tracking != .relocalizing,
              !isRelocalizing, !isClosingSegment, thermal != .stop
        else {
            return false
        }
        switch step {
        case .ready: return storage?.canStart ?? true
        case .paused: return true
        default: return false
        }
    }


    init() {
        session.delegateQueue = processor.queue
        session.delegate = processor
        observeEvents()
        observeThermalState()
        observeMemoryWarnings()
    }

    /// One line of the open package's event log; nothing without a package.
    func log(_ name: String, _ fields: [String: Any] = [:]) {
        raw?.event(name, fields)
    }

    func perform(_ action: CaptureAction) {
        switch action {
        case .record: startRecording()
        case .pause: Task { await pauseRecording() }
        case .resume: resumeRecording()
        case .finish: Task { await finishRecording() }
        case .newCapture: startOver()
        case .skipStage:
            log("stageSkipped", ["stage": "\(coverage.stage.stage)"])
            processor.coverage.skipStage()
        case .dismissNote: dismissNote()
        }
    }

    /// Before recording, a tap on a surface makes it the main wall's direction. From Record on,
    /// taps do nothing: the wall model is the app's business, and a stray tap must not change
    /// what counts mid-scan.
    func handleTap(_ tap: WallTap) {
        guard step == .ready, let hit = tap.hit else {
            if step != .ready {
                log("tapIgnored")
            }
            return
        }
        processor.coverage.setReference(at: hit)
    }

    private func startOver() {
        guard step == .finished else {
            return
        }
        result = nil
        stats = RecordingStats()
        errorMessage = nil
        note = nil
        lowLightNoted = false
        step = .ready
        processor.coverage.reset()
    }
}

import ARKit
import Observation
import UIKit

/// Owns the AR session and drives the capture flow on the phone: wall box, recording in
/// segments, coverage and the summary.
@MainActor
@Observable
final class CaptureController: CaptureDriving {
    let session = ARSession()
    let isMock = false

    var step = CaptureStep.markWall
    var wallBox = WallBoxBuilder()
    var coverage = CoverageDisplay()
    var hints: [CaptureHint] = []
    var stats = RecordingStats()
    var storage: StorageStatus?
    var result: CaptureResult?
    var errorMessage: String?
    var lockWarning: String?
    var trackingHint: String?
    var tracking = TrackingStatus.notAvailable
    var thermal = ThermalPolicy(ProcessInfo.processInfo.thermalState)
    /// True while ARKit looks for the origin of the earlier segments.
    var isRelocalizing = false
    /// True while a segment's video is being closed.
    var isClosingSegment = false

    @ObservationIgnored let processor = FrameProcessor()
    @ObservationIgnored let cameraLock = CameraLock()
    @ObservationIgnored let limits = CaptureLimits()
    @ObservationIgnored var recorder: CaptureRecorder?
    @ObservationIgnored var sessionRequest = 0
    @ObservationIgnored var limitWatch: Task<Void, Never>?
    @ObservationIgnored var relocalizationWatch: Task<Void, Never>?
    /// Counts world origins: it rises whenever the session starts over without the old one.
    @ObservationIgnored var worldFrame = 0
    /// `worldFrame` when the open package started; segment frames are counted from it.
    @ObservationIgnored var packageWorldFrame = 0
    @ObservationIgnored var firstWallBox: WallBoxRecord?
    @ObservationIgnored var worldMap: ARWorldMap?
    /// The mesh when the last segment was paused, in the package's origin.
    @ObservationIgnored var pausedMesh: MeshSnapshot?

    var notices: [String] {
        [errorMessage, lockWarning, thermal.warning, trackingHint].compactMap(\.self)
    }

    var canRecord: Bool {
        // Limited tracking (few features, fast motion) does not block: the frames say so.
        guard wallBox.box != nil, tracking != .notAvailable, tracking != .relocalizing,
              !isRelocalizing, !isClosingSegment, thermal != .stop
        else {
            return false
        }
        switch step {
        case .markWall: return storage?.canStart ?? true
        case .paused: return true
        default: return false
        }
    }

    /// Taps place the wall box while it is being marked.
    var acceptsTaps: Bool {
        step == .markWall
    }

    init() {
        session.delegateQueue = processor.queue
        session.delegate = processor
        observeEvents()
        observeThermalState()
    }

    func perform(_ action: CaptureAction) {
        switch action {
        case .resetWallBox: changeWallBox { $0.reset() }
        case .setWallHeight(let height): changeWallBox { $0.setHeight(height) }
        case .setWallFront(let front): changeWallBox { $0.setFront(front) }
        case .record: startRecording()
        case .pause: Task { await pauseRecording() }
        case .resume: resumeRecording()
        case .finish: Task { await finishRecording() }
        case .newCapture: startOver()
        }
    }

    func handleTap(_ tap: WallTap) {
        guard acceptsTaps else {
            return
        }
        changeWallBox { $0.tap(hit: tap.hit, ray: tap.ray, camera: tap.camera) }
    }

    private func changeWallBox(_ change: (inout WallBoxBuilder) -> Void) {
        guard acceptsTaps else {
            return
        }
        let before = wallBox.box
        change(&wallBox)
        if wallBox.box != before {
            processor.coverage.setBox(wallBox.box)
        }
    }

    private func startOver() {
        guard step == .finished else {
            return
        }
        result = nil
        stats = RecordingStats()
        errorMessage = nil
        step = .markWall
        processor.coverage.setBox(wallBox.box)
    }
}

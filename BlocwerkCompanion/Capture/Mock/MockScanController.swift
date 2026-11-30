import Foundation
import Observation
import simd

/// Drives the capture screen from a mock scene and its scripted camera path, with the same
/// coverage helper, recorder and package as a real capture.
@MainActor
@Observable
final class MockScanController: CaptureDriving {
    /// The software-rendered video is 720p, a third of 4K across: green asks for the detail
    /// 4K gives at the same distance.
    nonisolated static let greenMillimetresPerPixel = CoverageRules.greenMillimetresPerPixel * 3

    let isMock = true

    var mockSceneTitle: String? {
        scene.title
    }
    let scene: any MockScene
    let options: MockScanOptions

    var step = CaptureStep.ready
    var coverage = CoverageDisplay()
    var overlay: [OverlayChunk] = []
    var overlayVersion = 0
    var hints: [CaptureHint] = []
    var isMovingTooFast = false
    var target: HintTarget?
    var stats = RecordingStats()
    var result: CaptureResult?
    var errorMessage: String?
    var cameraTransform: simd_float4x4
    let storage: StorageStatus? = nil

    @ObservationIgnored var session = CoverageSession(greenMillimetresPerPixel: MockScanController.greenMillimetresPerPixel)
    @ObservationIgnored var reveal: MockMeshReveal
    @ObservationIgnored var recorder: CaptureRecorder?
    @ObservationIgnored var frameIndex = 0
    @ObservationIgnored var runner: Task<Void, Never>?
    @ObservationIgnored let renderer: MockFrameRenderer
    @ObservationIgnored let root: URL

    var path: MockCameraPath {
        scene.path
    }

    var notices: [String] {
        [errorMessage].compactMap(\.self)
    }

    var canRecord: Bool {
        step == .ready || step == .paused
    }

    init(scene: any MockScene = SyntheticWall.home(), options: MockScanOptions, root: URL = PackageStore.defaultRoot) {
        self.scene = scene
        self.options = options
        self.root = root
        cameraTransform = scene.overview
        renderer = MockFrameRenderer(scene: scene)
        reveal = MockMeshReveal(scene: scene)
    }

    func perform(_ action: CaptureAction) {
        switch action {
        case .record: startRecording()
        case .pause: Task { await pause() }
        case .resume: resume()
        case .finish: Task { await finish() }
        case .newCapture: startOver()
        case .dismissNote: break
        case .skipStage:
            session.skipStage()
            publish(session.update(hints: hints, includeOverlay: true))
        }
    }

    /// Before recording, a tap on a surface makes it the main wall's direction; while recording
    /// taps do nothing.
    func handleTap(_ tap: WallTap) {
        guard step == .ready, let hit = tap.hit, session.setReference(at: hit) else {
            return
        }
        publish(session.update(hints: hints, includeOverlay: false))
    }

    /// Shows what the camera sees from where it waits, then runs the scripted parts.
    func start() async {
        await look(from: cameraTransform)
        if options.autoRecord {
            try? await Task.sleep(for: .seconds(1.5))
            startRecording()
        }
    }

    /// Leaving the mock screen pauses a recording, like leaving the capture tab.
    func stop() {
        if step == .recording {
            Task { await pause() }
        }
    }

    /// Lets the mesh grow from one pose, without recording.
    func look(from pose: simd_float4x4) async {
        guard let frame = await renderer.render(pose: MockCameraPath.sensorPose(pose), time: 0, withDepth: false) else {
            return
        }
        absorb(frame, includeOverlay: true)
    }

    /// The mesh grows from the frame, then the frame goes to the coverage helper.
    func absorb(_ frame: MockFrame, includeOverlay: Bool) {
        if let depth = frame.coverage.depth, reveal.reveal(from: frame.coverage.camera, visibility: depth),
           includeOverlay {
            session.setMesh(reveal.mesh)
        }
        publish(session.observe(frame.coverage, includeOverlay: includeOverlay))
    }

    func publish(_ update: CoverageUpdate) {
        coverage = update.display
        hints = step == .recording ? update.hints : []
        isMovingTooFast = step == .recording && update.isMovingTooFast
        target = step == .recording ? update.target : nil
        if let geometry = update.overlay {
            overlay = geometry
            overlayVersion += 1
        }
    }

    private func startOver() {
        guard step == .finished else {
            return
        }
        result = nil
        stats = RecordingStats()
        frameIndex = 0
        cameraTransform = scene.overview
        session.reset()
        session.setMesh(reveal.mesh)
        publish(session.update(hints: [], includeOverlay: true))
        step = .ready
    }
}

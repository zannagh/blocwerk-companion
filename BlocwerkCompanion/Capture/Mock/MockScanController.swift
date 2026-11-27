import Foundation
import Observation
import simd

/// Drives the capture screen from a synthetic wall and a scripted camera path, with the same
/// coverage helper, recorder and package as a real capture.
@MainActor
@Observable
final class MockScanController: CaptureDriving {
    let isMock = true
    let wall = SyntheticWall.home()
    let path = MockCameraPath.standard()
    let options: MockScanOptions

    var step = CaptureStep.markWall
    var wallBox = WallBoxBuilder()
    var coverage = CoverageDisplay()
    var hints: [CaptureHint] = []
    var stats = RecordingStats()
    var result: CaptureResult?
    var errorMessage: String?
    var cameraTransform = MockCameraPath.overview
    let storage: StorageStatus? = nil

    @ObservationIgnored var session = CoverageSession()
    @ObservationIgnored var recorder: CaptureRecorder?
    @ObservationIgnored var frameIndex = 0
    @ObservationIgnored var runner: Task<Void, Never>?
    @ObservationIgnored let renderer: MockFrameRenderer
    @ObservationIgnored let root: URL

    var notices: [String] {
        [errorMessage].compactMap(\.self)
    }

    var canRecord: Bool {
        wallBox.box != nil && (step == .markWall || step == .paused)
    }

    init(options: MockScanOptions, root: URL = PackageStore.defaultRoot) {
        self.options = options
        self.root = root
        renderer = MockFrameRenderer(wall: wall)
    }

    func perform(_ action: CaptureAction) {
        switch action {
        case .resetWallBox: changeWallBox { $0.reset() }
        case .setWallHeight(let height): changeWallBox { $0.setHeight(height) }
        case .setWallFront(let front): changeWallBox { $0.setFront(front) }
        case .record: startRecording()
        case .pause: Task { await pause() }
        case .resume: resume()
        case .finish: Task { await finish() }
        case .newCapture: startOver()
        }
    }

    func handleTap(_ tap: WallTap) {
        guard step == .markWall else {
            return
        }
        changeWallBox { $0.tap(hit: tap.hit, ray: tap.ray, camera: tap.camera) }
    }

    /// Runs the scripted parts the options ask for.
    func start() async {
        guard options.autoWallBox, wallBox.box == nil else {
            return
        }
        let camera = cameraTransform.columns.3
        let eye = SIMD3<Float>(camera.x, camera.y, camera.z)
        for target in [SIMD3<Float>(-2, 0.02, -2), [2, 0.02, -2], [-0.4, 3, -2]] {
            try? await Task.sleep(for: .milliseconds(500))
            let ray = Ray(origin: eye, direction: simd_normalize(target - eye))
            handleTap(WallTap(hit: wall.raycast(ray), ray: ray, camera: eye))
        }
        if options.autoRecord {
            try? await Task.sleep(for: .milliseconds(500))
            startRecording()
        }
    }

    /// Leaving the mock screen pauses a recording, like leaving the capture tab.
    func stop() {
        if step == .recording {
            Task { await pause() }
        }
    }

    private func changeWallBox(_ change: (inout WallBoxBuilder) -> Void) {
        guard step == .markWall else {
            return
        }
        let before = wallBox.box
        change(&wallBox)
        guard wallBox.box != before else {
            return
        }
        session.setBox(wallBox.box)
        session.setSurface(wall.surfaceSamples())
        coverage = session.update(hints: []).display
    }

    private func startOver() {
        guard step == .finished else {
            return
        }
        result = nil
        stats = RecordingStats()
        frameIndex = 0
        cameraTransform = MockCameraPath.overview
        session.setBox(wallBox.box)
        session.setSurface(wall.surfaceSamples())
        coverage = session.update(hints: []).display
        step = .markWall
    }
}

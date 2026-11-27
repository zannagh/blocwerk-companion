import Foundation

/// The coverage helper over a whole capture: the surfel map, whether frames count, the
/// reference plane and the hints of the latest frame. Pure; the phone runs it on a background
/// queue, the mock scan directly.
struct CoverageSession: Sendable {
    /// The reference is picked during this long after recording starts, then kept.
    static let referenceSettleTime: TimeInterval = 3

    private(set) var map = SurfelMap()
    /// Frames add views only while recording.
    var isCounting = false {
        didSet {
            if isCounting, countingSince == nil {
                countingSince = previous?.timestamp
            }
        }
    }
    private(set) var referenceIsManual = false
    private var previous: CoverageFrame?
    private var countingSince: TimeInterval?
    private var version = 0

    init(greenMillimetresPerPixel: Float = CoverageRules.greenMillimetresPerPixel) {
        map.greenMillimetresPerPixel = greenMillimetresPerPixel
    }

    mutating func setMesh(_ mesh: MeshSnapshot) {
        map.setMesh(mesh)
        version += 1
    }

    /// The surface from triangles already without floor, for example after a reset.
    mutating func setSurfaceTriangles(_ triangles: [SurfaceTriangle]) {
        var mesh = MeshSnapshot()
        for triangle in triangles {
            mesh.append(vertices: [triangle.a, triangle.b, triangle.c], indices: [0, 1, 2], classifications: [0])
        }
        setMesh(mesh)
    }

    /// Starts over for a new capture: no views, a new reference.
    mutating func reset() {
        let threshold = map.greenMillimetresPerPixel
        self = CoverageSession(greenMillimetresPerPixel: threshold)
    }

    /// Uses the surface at a tapped point as the reference. Returns false when nothing is there.
    @discardableResult
    mutating func setReference(at point: SIMD3<Float>) -> Bool {
        guard let plane = ReferenceFinder.plane(at: point, in: map.surfels) else {
            return false
        }
        map.reference = plane
        referenceIsManual = true
        version += 1
        return true
    }

    mutating func observe(_ frame: CoverageFrame, includeOverlay: Bool = false) -> CoverageUpdate {
        defer { previous = frame }
        pickReference(at: frame)
        guard isCounting else {
            return update(hints: [], includeOverlay: includeOverlay)
        }
        if countingSince == nil {
            countingSince = frame.timestamp
        }
        let observation = if let depth = frame.depth {
            map.observe(frame.camera, visibility: depth)
        } else {
            map.observe(frame.camera, visibility: AlwaysVisible())
        }
        if observation.counted {
            version += 1
        }
        let blur = previous.map {
            MotionBlur.pixels(
                from: $0.camera, to: frame.camera, interval: frame.timestamp - $0.timestamp,
                exposureDuration: frame.exposureDuration, distance: observation.medianDistance)
        } ?? 0
        let input = GuidanceInput(
            observation: observation, blurPixels: blur, exposureDuration: frame.exposureDuration,
            ambientIntensity: frame.ambientIntensity, summary: map.summary,
            weakSpot: WeakSpotFinder.hint(in: map, camera: frame.camera))
        return update(hints: CaptureGuidance.hints(for: input), includeOverlay: includeOverlay)
    }

    func update(hints: [CaptureHint], includeOverlay: Bool = false) -> CoverageUpdate {
        let display = CoverageDisplay(
            summary: map.summary, strip: map.stripCells, reference: map.reference,
            referenceIsManual: referenceIsManual, version: version)
        return CoverageUpdate(display: display, hints: hints, overlay: includeOverlay ? map.overlay() : nil)
    }

    /// Automatic until a few seconds into recording, or until a tap chose one.
    private mutating func pickReference(at frame: CoverageFrame) {
        guard !referenceIsManual else {
            return
        }
        if map.reference != nil, let since = countingSince, frame.timestamp - since > Self.referenceSettleTime {
            return
        }
        if let found = ReferenceFinder.find(in: map.surfels, camera: frame.camera.position), found != map.reference {
            map.reference = found
            version += 1
        }
    }
}

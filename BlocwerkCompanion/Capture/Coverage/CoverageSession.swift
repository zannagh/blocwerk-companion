import Foundation

/// The coverage helper over a whole capture: the surfel map, whether frames count, the
/// reference plane and the hints of the latest frame. Pure; the phone runs it on a background
/// queue, the mock scan directly.
struct CoverageSession: Sendable {
    /// The reference keeps being refined this long into recording, then it is kept.
    static let referenceSettleTime: TimeInterval = 30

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
    /// How long each wall direction's area has been in view.
    private var referenceScores: [Int: Float] = [:]
    private var motion = MotionGuard()
    private var target: HintTarget?

    init(greenMillimetresPerPixel: Float = CoverageRules.greenMillimetresPerPixel) {
        map.greenMillimetresPerPixel = greenMillimetresPerPixel
    }

    /// A mesh from before a pause, shown while ARKit relocalises; cleared once it has, so two
    /// origins never mix.
    var retainedMesh: MeshSnapshot?

    mutating func setMesh(_ mesh: MeshSnapshot) {
        map.setMesh(mesh)
        version += 1
    }



    /// Starts over for a new capture: no views, a new reference. The mesh stays when the origin
    /// does; a new origin starts without it.
    mutating func reset(keepingMesh: Bool = true) {
        let threshold = map.greenMillimetresPerPixel
        let mesh = map.mesh
        self = CoverageSession(greenMillimetresPerPixel: threshold)
        if keepingMesh {
            map.setMesh(mesh)
        }
    }

    /// Uses the surface at a tapped point as the reference. Returns false when nothing is there.
    @discardableResult
    mutating func setReference(at point: SIMD3<Float>) -> Bool {
        guard let plane = ReferenceFinder.plane(at: point, in: map.surfels) else {
            return false
        }
        map.setReference(plane)
        referenceIsManual = true
        version += 1
        return true
    }

    mutating func observe(_ frame: CoverageFrame, includeOverlay: Bool = false) -> CoverageUpdate {
        defer { previous = frame }
        pickReference(at: frame)
        let mask = frame.depth.map { map.wallMask(from: frame.camera, visibility: $0) }
            ?? map.wallMask(from: frame.camera, visibility: AlwaysVisible())
        guard isCounting else {
            // The phone's heights tell the floor and the ceiling apart before recording too.
            map.noteCamera(frame.camera)
            motion.reset()
            target = nil
            var idle = update(hints: [], includeOverlay: includeOverlay)
            idle.wallMask = mask
            return idle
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
        target = TargetFinder.target(in: map, camera: frame.camera, previous: target)
        let input = GuidanceInput(
            observation: observation, exposureDuration: frame.exposureDuration,
            ambientIntensity: frame.ambientIntensity,
            target: target.map { TargetHint.hint(for: $0, map: map, camera: frame.camera) })
        let hint = CaptureGuidance.hint(for: input)
        var result = update(hints: hint.map { [$0] } ?? [], includeOverlay: includeOverlay)
        result.isMovingTooFast = motion.update(blur: blur, at: frame.timestamp)
        result.target = hint.flatMap { if case .target = $0 { target } else { nil } }
        result.wallMask = mask
        return result
    }

    func update(hints: [CaptureHint], includeOverlay: Bool = false) -> CoverageUpdate {
        let display = CoverageDisplay(
            summary: map.summary, strip: map.strip(), reference: map.reference,
            referenceIsManual: referenceIsManual, version: version)
        return CoverageUpdate(
            display: display, hints: hints, overlay: includeOverlay ? map.overlay(tinted: countingSince == nil) : nil)
    }

    /// Automatic until half a minute into recording, or until a tap chose one: the direction
    /// whose area has been in view longest.
    private mutating func pickReference(at frame: CoverageFrame) {
        guard !referenceIsManual else {
            return
        }
        if map.reference != nil, let since = countingSince, frame.timestamp - since > Self.referenceSettleTime {
            return
        }
        let seconds = previous.map { Float(min(max(frame.timestamp - $0.timestamp, 0), 0.5)) } ?? 0.2
        ReferenceFinder.score(map.surfels, camera: frame.camera, seconds: seconds, into: &referenceScores)
        let found = ReferenceFinder.plane(scores: referenceScores, surfels: map.surfels, camera: frame.camera.position)
        if let found, found != map.reference {
            map.setReference(found)
            version += 1
        }
    }
}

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
    var version = 0
    /// How long each wall direction's area has been in view.
    private var referenceScores: [Int: Float] = [:]
    private var motion = MotionGuard()
    var target: HintTarget?
    /// The four stages of the scan.
    var stages = StageTracker()
    /// Notices when filming adds nothing new.
    var stalls = StallWatch()
    /// Keeps a hint up long enough to act on.
    var hintHold = HintHold()
    /// The previous frame's distance to the wall, for its motion blur.
    private var lastDistance: Float?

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
            stages.pause()
            stalls.restart()
            target = nil
            var idle = update(hints: [], includeOverlay: includeOverlay)
            idle.wallMask = mask
            return idle
        }
        if countingSince == nil {
            countingSince = frame.timestamp
        }
        let blur = previous.map {
            MotionBlur.pixels(
                from: $0.camera, to: frame.camera, interval: frame.timestamp - $0.timestamp,
                exposureDuration: frame.exposureDuration, distance: lastDistance)
        } ?? 0
        let steady = blur <= CoverageRules.steadyBlurPixels
        let observation = if let depth = frame.depth {
            map.observe(frame.camera, visibility: depth, isSteady: steady)
        } else {
            map.observe(frame.camera, visibility: AlwaysVisible(), isSteady: steady)
        }
        lastDistance = observation.medianDistance ?? lastDistance
        if observation.counted {
            version += 1
        }
        let input = GuidanceInput(
            observation: observation, exposureDuration: frame.exposureDuration,
            target: stageHint(for: frame, observation: observation))
        let wanted = CaptureGuidance.hint(for: input)
        let map = map
        let shown = hintHold.update(
            wanted, target: HintHold.isTarget(wanted) ? target : nil, at: frame.timestamp,
            isShownDone: { [hintHold] in
                hintHold.target.map { !TargetFinder.isWeak($0, in: map, camera: frame.camera) } ?? false
            })
        var result = update(hints: shown.hint.map { [$0] } ?? [], includeOverlay: includeOverlay)
        result.isMovingTooFast = motion.update(blur: blur, at: frame.timestamp)
        result.target = shown.target
        result.wallMask = mask
        return result
    }

    func update(hints: [CaptureHint], includeOverlay: Bool = false) -> CoverageUpdate {
        let tint = overlayTint
        let display = CoverageDisplay(
            summary: map.summary, strip: map.strip(tint: tint), reference: map.reference,
            referenceIsManual: referenceIsManual, version: version, stage: stages.status,
            isRecording: countingSince != nil)
        return CoverageUpdate(
            display: display, hints: hints, overlay: includeOverlay ? map.overlay(tint: tint) : nil)
    }

    /// One tint for the whole wall: blue before recording (what counts), neutral during the far
    /// pass (the outline being found, never green); nil shows the coverage colours.
    var overlayTint: OverlayTone? {
        if countingSince == nil {
            return .wall
        }
        return stages.stage == .farPass && !stages.status.isComplete ? .outline : nil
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

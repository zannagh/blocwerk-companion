import Foundation

/// The coverage helper over a whole capture: the map for the current wall box, whether frames
/// count, and the hints of the latest frame. Pure; the phone runs it on a background queue,
/// the mock scan directly.
struct CoverageSession: Sendable {
    private(set) var map: CoverageMap?
    /// Frames add views only while recording.
    var isCounting = false
    private var previous: CoverageFrame?
    private var version = 0

    mutating func setBox(_ box: WallBox?) {
        map = box.map(CoverageMap.init)
        previous = nil
        version += 1
    }

    mutating func setSurface(_ samples: [SurfaceSample]) {
        map?.setSurface(samples)
        version += 1
    }

    mutating func observe(_ frame: CoverageFrame) -> CoverageUpdate {
        guard var map else {
            return CoverageUpdate(display: CoverageDisplay(), hints: [])
        }
        defer { previous = frame }
        guard isCounting else {
            return update(hints: [])
        }
        let observation = if let depth = frame.depth {
            map.observe(frame.camera, visibility: depth)
        } else {
            map.observe(frame.camera, visibility: AlwaysVisible())
        }
        self.map = map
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
            ambientIntensity: frame.ambientIntensity, summary: map.summary)
        return update(hints: CaptureGuidance.hints(for: input))
    }

    func update(hints: [CaptureHint]) -> CoverageUpdate {
        guard let map else {
            return CoverageUpdate(display: CoverageDisplay(), hints: hints)
        }
        let display = CoverageDisplay(
            patches: map.coloredPatches, summary: map.summary,
            wallSize: SIMD2<Float>(map.box.width, map.box.height), version: version)
        return CoverageUpdate(display: display, hints: hints)
    }
}

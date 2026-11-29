import simd

/// Finds the weakest part of the surface near the camera, for a hint that points to it.
enum WeakSpotFinder {
    /// Only surfels this close count as nearby, in metres.
    static let reach: Float = 3

    static func hint(in map: SurfelMap, camera: CoverageCamera) -> CaptureHint? {
        var best: (status: CoverageStatus, angle: Float, surfel: Surfel)?
        for surfel in map.counted.compactMap({ map.surfels[$0] }) {
            let toSurfel = surfel.centre - camera.position
            let distance = simd_length(toSurfel)
            guard distance < reach, distance > 0 else {
                continue
            }
            let status = map.status(of: surfel)
            guard status != .green else {
                continue
            }
            // Weakest first, then closest to where the camera looks.
            let angle = acos(simd_dot(toSurfel / distance, camera.forward).clampedToUnit)
            if best.map({ (status, angle) < ($0.status, $0.angle) }) ?? true {
                best = (status, angle, surfel)
            }
        }
        guard let best,
              let need = HintNeed(
                  views: map.views[best.surfel.key] ?? SurfelViews(), facesDown: map.needsUnderside(best.surfel),
                  greenMillimetresPerPixel: map.greenThreshold(for: best.surfel),
                  isConfined: map.isRelaxed(best.surfel))
        else {
            return nil
        }
        return .weakArea(HintDirection(of: best.surfel.centre, from: camera), need)
    }
}

extension Float {
    var clampedToUnit: Float {
        Swift.min(Swift.max(self, -1), 1)
    }
}

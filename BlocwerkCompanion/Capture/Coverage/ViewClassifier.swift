import simd

/// Whether a camera sees a patch well enough to count, and from which direction.
enum ViewClassifier {
    private static let maximumIncidenceCosine = cos(CoverageRules.maximumIncidenceDegrees * .pi / 180)
    private static let frontalCosine = cos(CoverageRules.frontalDegrees * .pi / 180)
    private static let lookingUpSine = sin(CoverageRules.lookingUpDegrees * .pi / 180)

    /// Nil when the camera is too close, too far or looks at the patch too flat.
    static func bin(of patch: CoveragePatch, from camera: SIMD3<Float>, wallRight: SIMD3<Float>) -> ViewBins? {
        let toCamera = camera - patch.centre
        let distance = simd_length(toCamera)
        guard CoverageRules.distance.contains(distance) else {
            return nil
        }
        let direction = toCamera / distance
        let cosine = simd_dot(direction, patch.normal)
        guard cosine >= maximumIncidenceCosine else {
            return nil
        }
        let below: ViewBins = direction.y <= -lookingUpSine ? .lookingUp : []
        return patchBin(direction, cosine: cosine, normal: patch.normal, wallRight: wallRight).union(below)
    }

    /// The patch-relative bin. Under a roof, "below" in the patch's own frame would put the
    /// camera between patch and wall, so looking up is judged separately against gravity.
    private static func patchBin(
        _ direction: SIMD3<Float>, cosine: Float, normal: SIMD3<Float>, wallRight: SIMD3<Float>
    ) -> ViewBins {
        if cosine >= frontalCosine {
            return .frontal
        }
        let (right, up) = tangents(of: normal, wallRight: wallRight)
        let sideways = simd_dot(direction, right)
        let upwards = simd_dot(direction, up)
        if abs(upwards) >= abs(sideways) {
            return upwards > 0 ? .fromAbove : .fromBelow
        }
        return sideways > 0 ? .fromRight : .fromLeft
    }

    /// The patch's own right and up: the wall's right laid into the surface, and the direction
    /// up the surface. On a roof, "up" points out from the wall.
    static func tangents(of normal: SIMD3<Float>, wallRight: SIMD3<Float>) -> (SIMD3<Float>, SIMD3<Float>) {
        var right = wallRight - normal * simd_dot(wallRight, normal)
        if simd_length(right) < 1e-3 {
            right = simd_cross(WallBox.up, normal)
        }
        right = simd_normalize(right)
        return (right, simd_cross(normal, right))
    }
}

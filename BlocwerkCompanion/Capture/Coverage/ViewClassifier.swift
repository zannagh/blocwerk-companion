import simd

/// Whether a camera sees a surfel well enough to count, and from which direction.
enum ViewClassifier {
    private static let maximumIncidenceCosine = cos(CoverageRules.maximumIncidenceDegrees * .pi / 180)
    private static let frontalCosine = cos(CoverageRules.frontalDegrees * .pi / 180)
    private static let lookingUpSine = sin(CoverageRules.lookingUpDegrees * .pi / 180)

    /// Nil when the camera is too close, too far or looks at the surfel too flat.
    /// - Parameter referenceRight: the wall's right, for surfels without a horizontal right of
    ///   their own (roofs).
    static func bin(of surfel: Surfel, from camera: SIMD3<Float>, referenceRight: SIMD3<Float>? = nil) -> ViewBins? {
        view(of: surfel, from: camera, referenceRight: referenceRight)?.bin
    }

    /// The view with its direction and angle; nil like `bin`.
    static func view(of surfel: Surfel, from camera: SIMD3<Float>, referenceRight: SIMD3<Float>? = nil) -> ViewSample? {
        let toCamera = camera - surfel.centre
        let distance = simd_length(toCamera)
        guard CoverageRules.distance.contains(distance) else {
            return nil
        }
        let direction = toCamera / distance
        let cosine = simd_dot(direction, surfel.normal)
        guard cosine >= maximumIncidenceCosine else {
            return nil
        }
        let below: ViewBins = direction.y <= -lookingUpSine ? .lookingUp : []
        let bin = surfelBin(direction, cosine: cosine, normal: surfel.normal, referenceRight: referenceRight).union(below)
        return ViewSample(bin: bin, direction: direction, cosine: cosine, distance: distance)
    }

    /// The bin relative to the surfel's own normal. Under a roof, "below" in the surfel's frame
    /// would put the camera behind the wall, so looking up is judged against gravity instead.
    private static func surfelBin(
        _ direction: SIMD3<Float>, cosine: Float, normal: SIMD3<Float>, referenceRight: SIMD3<Float>?
    ) -> ViewBins {
        if cosine >= frontalCosine {
            return .frontal
        }
        let (right, up) = tangents(of: normal, referenceRight: referenceRight)
        let sideways = simd_dot(direction, right)
        let upwards = simd_dot(direction, up)
        if abs(upwards) >= abs(sideways) {
            return upwards > 0 ? .fromAbove : .fromBelow
        }
        return sideways > 0 ? .fromRight : .fromLeft
    }

    /// The surfel's own right (horizontal, along the surface) and up (up the surface). A roof
    /// has no horizontal right of its own: it uses the reference's, or world x.
    static func tangents(of normal: SIMD3<Float>, referenceRight: SIMD3<Float>? = nil) -> (SIMD3<Float>, SIMD3<Float>) {
        var right = simd_cross(SIMD3<Float>(0, 1, 0), normal)
        if simd_length(right) < 0.3 {
            let fallback = referenceRight ?? SIMD3<Float>(1, 0, 0)
            right = fallback - normal * simd_dot(fallback, normal)
        }
        right = simd_normalize(right)
        return (right, simd_cross(normal, right))
    }
}

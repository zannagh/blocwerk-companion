import simd

/// Which surfels belong to the wall: near the reference plane and facing roughly like it. The
/// ceiling, side walls, people and gear do not hold the percentage down.
enum WallSelection {
    /// In front of or behind the reference plane, in metres. Overhangs and volumes stick out:
    /// the Attic's 47° overhang reaches 2.4 m out from its base, and the plane's point can lie
    /// anywhere along it, so 1.5 m was too tight.
    static let reach: Float = 2.0
    /// Largest angle between a surfel's normal and the reference normal.
    static let maximumDegrees: Float = 70
    private static let minimumCosine = cos(maximumDegrees * .pi / 180)

    /// Every surfel without a reference yet.
    static func counted(_ surfels: [SurfelKey: Surfel], reference: ReferencePlane?) -> Set<SurfelKey> {
        guard let reference else {
            return Set(surfels.keys)
        }
        let origin = reference.origin
        let normal = reference.direction
        return Set(surfels.values.lazy.filter { surfel in
            abs(simd_dot(surfel.centre - origin, normal)) <= reach
                && simd_dot(surfel.normal, normal) >= minimumCosine
        }.map(\.key))
    }
}

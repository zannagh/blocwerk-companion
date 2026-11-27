import simd

/// Finds surfels without room in front of them: walking out along the normal meets another
/// wall surface, facing back, before the shortest distance a view counts from plus room for
/// the hand and arm holding the phone (the walls of a narrow alcove).
enum ConfinedSurfels {
    /// Room behind the phone, in metres.
    static let handRoom: Float = 0.25
    /// Steps along the normal, in metres. They start beyond one cell diagonal, so the other
    /// side of a plain inside corner does not count.
    private static let steps = Array(stride(
        from: Float(0.2), through: CoverageRules.distance.lowerBound + handRoom, by: 0.05))

    /// - Parameter walls: surfels made of static surface (ARKit's wall and ceiling classes);
    ///   only they block, so a person or gear standing in front of the wall does not.
    static func find(in surfels: [SurfelKey: Surfel], walls: Set<SurfelKey>) -> Set<SurfelKey> {
        var result = Set<SurfelKey>()
        for surfel in surfels.values {
            let blocked = steps.contains { step in
                let key = SurfelKey(surfel.centre + surfel.normal * step)
                guard key != surfel.key, walls.contains(key), let other = surfels[key] else {
                    return false
                }
                return simd_dot(other.normal, surfel.normal) < -0.5
            }
            if blocked {
                result.insert(surfel.key)
            }
        }
        return result
    }
}

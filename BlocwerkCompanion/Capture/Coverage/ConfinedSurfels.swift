import simd

/// Finds surfels without room in front of them: walking out along the normal meets another
/// surfel before the shortest distance a view counts from, plus room for the hand and arm
/// holding the phone.
enum ConfinedSurfels {
    /// Room behind the phone, in metres.
    static let handRoom: Float = 0.25
    /// Steps along the normal, in metres, starting clear of the surfel's own cell.
    private static let steps = Array(stride(
        from: Float(0.1), through: CoverageRules.distance.lowerBound + handRoom, by: 0.05))

    static func find(in surfels: [SurfelKey: Surfel]) -> Set<SurfelKey> {
        var result = Set<SurfelKey>()
        for surfel in surfels.values {
            let blocked = steps.contains { step in
                let key = SurfelKey(surfel.centre + surfel.normal * step)
                return key != surfel.key && surfels[key] != nil
            }
            if blocked {
                result.insert(surfel.key)
            }
        }
        return result
    }
}

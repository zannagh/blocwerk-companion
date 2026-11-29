import simd

/// Splits the surfels into roughly planar regions by growing from a seed over neighbouring
/// cells whose normal stays close to the region's mean normal. Large regions are the wall's
/// surfaces (panels, an overhang, a side wall); holds and gear fall into small ones.
enum SurfelRegions {
    /// Largest angle between a surfel's normal and its region's mean normal.
    static let maximumDegrees: Float = 25
    private static let minimumCosine = cos(maximumDegrees * .pi / 180)

    /// Each region's keys; the largest first.
    static func regions(of surfels: [SurfelKey: Surfel]) -> [[SurfelKey]] {
        var unvisited = Set(surfels.keys)
        var result: [[SurfelKey]] = []
        // Seeds in a fixed order, so the same mesh always gives the same regions.
        let seeds = surfels.values.sorted { ($0.area, $0.key.order) > ($1.area, $1.key.order) }.map(\.key)
        for seed in seeds where unvisited.contains(seed) {
            result.append(grow(from: seed, in: surfels, unvisited: &unvisited))
        }
        return result.sorted { $0.count > $1.count }
    }

    private static func grow(
        from seed: SurfelKey, in surfels: [SurfelKey: Surfel], unvisited: inout Set<SurfelKey>
    ) -> [SurfelKey] {
        unvisited.remove(seed)
        var members = [seed]
        var queue = [seed]
        var normalSum = surfels[seed].map { $0.normal * $0.area } ?? .zero
        var head = 0
        while head < queue.count {
            let key = queue[head]
            head += 1
            let mean = simd_normalize(normalSum)
            for neighbour in key.neighbours where unvisited.contains(neighbour) {
                guard let surfel = surfels[neighbour], simd_dot(surfel.normal, mean) >= minimumCosine else {
                    continue
                }
                unvisited.remove(neighbour)
                members.append(neighbour)
                queue.append(neighbour)
                normalSum += surfel.normal * surfel.area
            }
        }
        return members
    }
}

extension SurfelKey {
    /// The 26 cells around this one.
    var neighbours: [SurfelKey] {
        var result: [SurfelKey] = []
        result.reserveCapacity(26)
        for dx: Int32 in -1...1 {
            for dy: Int32 in -1...1 {
                for dz: Int32 in -1...1 where dx != 0 || dy != 0 || dz != 0 {
                    result.append(SurfelKey(x: x + dx, y: y + dy, z: z + dz))
                }
            }
        }
        return result
    }

    /// A total order, for stable results.
    var order: Int64 {
        (Int64(x) << 42) ^ (Int64(y) << 21) ^ Int64(z)
    }
}

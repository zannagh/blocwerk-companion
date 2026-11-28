import simd

/// Keeps the planned camera inside the room: in front of a surface, out of the way of the
/// opposite wall, at a height a person can hold a phone.
struct Room: Sendable {
    let triangles: [ColoredTriangle]
    /// Out of the main wall, horizontal: the way back into the room.
    let outward: SIMD3<Float>

    /// `distance` out along the facet's normal, or as far as there is space and the rest back
    /// into the room; `turn` metres sideways for an oblique view.
    func eye(_ target: SIMD3<Float>, _ facet: ModelFacet, _ distance: Float, _ turn: Float) -> SIMD3<Float> {
        let direction = reachable(facet.normal, from: target, distance: distance)
        let free = freeDistance(from: target, along: direction) * 0.7
        // Under a low overhang come closer rather than below crouching height.
        let lowest = FacetPathPlanner.phoneHeights.lowerBound
        let fits = direction.y < 0 ? max((target.y - lowest) / -direction.y, 0.55) : distance
        let open = min(distance, free)
        let along = min(open, fits)
        // Only missing space in front is made up by stepping back into the room.
        var eye = target + direction * along + outward * (distance - open) + facet.u * turn
        let heights = FacetPathPlanner.phoneHeights
        eye.y = min(max(eye.y, heights.lowerBound), heights.upperBound)
        return eye
    }

    /// Under an overhang the normal points at the floor: tilt the view up by up to 20°, still
    /// frontal, until a crouching person can hold the phone there.
    private func reachable(_ normal: SIMD3<Float>, from target: SIMD3<Float>, distance: Float) -> SIMD3<Float> {
        let lowest = FacetPathPlanner.phoneHeights.lowerBound
        var direction = normal
        for degrees in stride(from: Float(0), through: 20, by: 5) {
            direction = Self.tilt(normal, upBy: degrees)
            if target.y + direction.y * distance >= lowest {
                break
            }
        }
        return direction
    }

    private static func tilt(_ normal: SIMD3<Float>, upBy degrees: Float) -> SIMD3<Float> {
        let side = simd_cross(normal, SIMD3<Float>(0, 1, 0))
        guard simd_length(side) > 1e-3, degrees > 0 else {
            return normal
        }
        let rotation = simd_quatf(angle: degrees * .pi / 180, axis: simd_normalize(side))
        let tilted = rotation.act(normal)
        return tilted.y >= normal.y ? tilted : simd_quatf(angle: -degrees * .pi / 180, axis: simd_normalize(side)).act(normal)
    }

    private func freeDistance(from point: SIMD3<Float>, along direction: SIMD3<Float>) -> Float {
        let ray = Ray(origin: point + direction * 0.02, direction: direction)
        let hit = triangles.compactMap { $0.triangle.intersection(with: ray) }.min()
        return hit ?? .infinity
    }
}

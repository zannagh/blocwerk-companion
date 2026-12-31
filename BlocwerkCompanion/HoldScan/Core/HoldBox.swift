import simd

/// The box round one hold: a square on the wall and a depth away from it, in metres.
struct HoldBox: Codable, Equatable, Sendable {
    static let widths: ClosedRange<Float> = 0.08...0.8

    var plane: HoldPlane
    /// The middle of the box on the wall.
    var centre: SIMD3<Float>
    var width: Float

    var depth: Float {
        max(0.12, width * 0.8)
    }

    init(plane: HoldPlane, around position: SIMD3<Float>, width: Float) {
        self.plane = plane
        centre = plane.projected(position)
        self.width = min(max(width, Self.widths.lowerBound), Self.widths.upperBound)
    }

    /// From the hold's own axes to the world: x to the right and y up along the wall, z away from it.
    var frame: simd_float4x4 {
        let normal = simd_normalize(plane.normal)
        let up: SIMD3<Float> = abs(normal.y) > 0.95 ? [0, 0, -1] : [0, 1, 0]
        let right = simd_normalize(simd_cross(up, normal))
        let above = simd_cross(normal, right)
        return simd_float4x4(SIMD4(right, 0), SIMD4(above, 0), SIMD4(normal, 0), SIMD4(centre, 1))
    }

    /// The point the camera should look at.
    var target: SIMD3<Float> {
        centre + plane.normal * min(depth * 0.3, 0.08)
    }

    /// The corners in the world, with a little of the wall behind so that the cut finds the wall in the model.
    func corners(behind: Float) -> [SIMD3<Float>] {
        let half = width / 2
        let frame = frame
        var corners: [SIMD3<Float>] = []
        for x in [-half, half] {
            for y in [-half, half] {
                for z in [-behind, depth] {
                    let world = frame * SIMD4(x, y, z, 1)
                    corners.append(SIMD3(world.x, world.y, world.z))
                }
            }
        }
        return corners
    }
}

import simd

/// Attaches small pieces (holds, volumes, the edges of panels) to the wall surface they sit on:
/// at most `WallRules.reach` in front of it and close along it. Anything further off is not wall.
struct WallProximity {
    /// Cells of the lookup grid, in metres.
    private static let cell = WallRules.reach
    /// Behind a surface counts only this little, in metres: the mesh's own noise.
    private static let behind: Float = 0.15

    private let surfels: [SurfelKey: Surfel]
    private let assignment: [SurfelKey: Int]
    private var grid: [SIMD3<Int32>: [Surfel]] = [:]

    init(surfels: [SurfelKey: Surfel], assignment: [SurfelKey: Int]) {
        self.surfels = surfels
        self.assignment = assignment
        for key in assignment.keys {
            if let surfel = surfels[key] {
                grid[Self.cell(of: surfel.centre), default: []].append(surfel)
            }
        }
    }

    /// Adds each of `keys` that lies on a wall surface to that surface's segment.
    /// - Parameters:
    ///   - floor: pieces just above it are clutter on the mats.
    ///   - top: the wall's top; pieces above it are the ceiling.
    func attach(_ keys: [SurfelKey], floor: Float?, top: Float?, into result: inout [SurfelKey: Int]) {
        for key in keys {
            guard let surfel = surfels[key] else {
                continue
            }
            if let floor, surfel.centre.y < floor + WallRules.aboveFloor {
                continue
            }
            if let top, surfel.centre.y > top + WallRules.aboveTop {
                continue
            }
            guard let nearest = nearestSurface(to: surfel.centre), let segment = assignment[nearest.key] else {
                continue
            }
            // A face turned back towards the wall (the top of a hold under an overhang) cannot
            // be filmed from the room.
            if simd_dot(surfel.normal, nearest.normal) >= WallRules.facingRoomCosine {
                result[key] = segment
            }
        }
    }

    /// The closest surface surfel whose plane the point lies on or in front of, within reach.
    private func nearestSurface(to point: SIMD3<Float>) -> Surfel? {
        let home = Self.cell(of: point)
        var best: (distance: Float, surfel: Surfel)?
        for dx: Int32 in -1...1 {
            for dy: Int32 in -1...1 {
                for dz: Int32 in -1...1 {
                    for candidate in grid[home &+ SIMD3(dx, dy, dz)] ?? [] {
                        let offset = point - candidate.centre
                        let distance = simd_length(offset)
                        let height = simd_dot(offset, candidate.normal)
                        guard distance <= WallRules.reach, height >= -Self.behind else {
                            continue
                        }
                        if distance < best?.distance ?? .infinity {
                            best = (distance, candidate)
                        }
                    }
                }
            }
        }
        return best?.surfel
    }

    private static func cell(of point: SIMD3<Float>) -> SIMD3<Int32> {
        let scaled = (point / cell).rounded(.down)
        return SIMD3(Int32(scaled.x), Int32(scaled.y), Int32(scaled.z))
    }
}

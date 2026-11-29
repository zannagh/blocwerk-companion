import simd

/// Finds the wall in the mesh: its large planar regions facing within ±100° of the main wall
/// (the main wall, overhangs and side walls), without the floor, the mats and the ceiling; then
/// the holds and volumes on them (pieces within 0.6 m); then drops small isolated pieces.
enum WallModelBuilder {
    private static let sideCosine = cos(WallRules.maximumDegrees * .pi / 180)

    /// - Parameters:
    ///   - reference: the main wall's direction; without one every direction counts.
    ///   - lowestCamera: the lowest the phone has been, to tell the floor from a table.
    ///   - highestCamera: the highest it has been; downward surfaces far above it are ceiling.
    static func build(
        _ surfels: [SurfelKey: Surfel], reference: ReferencePlane?, lowestCamera: Float?, highestCamera: Float? = nil
    ) -> WallModel {
        let regions = SurfelRegions.regions(of: surfels).map { SurfelRegion(keys: $0, surfels: surfels) }
        let floor = floorHeight(of: regions, lowestCamera: lowestCamera)
        let phone = highestCamera ?? floor.map { $0 + SurfelMap.reachAboveFloor }
        let large = regions.filter { $0.area >= WallRules.surfaceArea && !isAboveReach($0, phone: phone) }
        let top = large.filter { isUpright($0, reference: reference, floor: floor) }.map(\.highest).max()
        let surfaces = large.filter { region in
            region.isHorizontalDown
                ? !isCeiling(region, top: top, floor: floor, phone: phone)
                : isUpright(region, reference: reference, floor: floor)
        }
        var assignment: [SurfelKey: Int] = [:]
        for (index, surface) in surfaces.enumerated() {
            for key in surface.keys {
                assignment[key] = index
            }
        }
        let small = regions.filter { $0.area < WallRules.surfaceArea }.flatMap(\.keys)
        WallProximity(surfels: surfels, assignment: assignment)
            .attach(small, floor: floor, top: top, into: &assignment)
        if let floor {
            dropFloorEdges(of: &assignment, surfels: surfels, floor: floor)
        }
        WallIsolation.dropSmallPieces(of: &assignment, surfels: surfels)
        let segments = makeSegments(surfaces, assignment: assignment, surfels: surfels, reference: reference)
        return WallModel(segments: segments, segmentOf: assignment, floor: floor, top: top)
    }

    /// The largest up-facing region below the lowest camera: the floor or the mats on it.
    static func floorHeight(of regions: [SurfelRegion], lowestCamera: Float?) -> Float? {
        regions
            .filter { $0.facesUp && $0.area >= WallRules.floorArea && $0.centre.y < (lowestCamera ?? .infinity) }
            .max { $0.area < $1.area }?
            .centre.y
    }

    /// Where the wall meets the floor, cells hold both and lean up: they are floor.
    private static func dropFloorEdges(of assignment: inout [SurfelKey: Int], surfels: [SurfelKey: Surfel], floor: Float) {
        for key in Array(assignment.keys) {
            guard let surfel = surfels[key] else {
                continue
            }
            if surfel.normal.y > WallRules.floorEdgeAbove, surfel.centre.y < floor + WallRules.aboveFloor {
                assignment[key] = nil
            }
        }
    }

    /// Facing within ±100° of the main wall, not up and not horizontal, and not below the floor.
    private static func isUpright(_ region: SurfelRegion, reference: ReferencePlane?, floor: Float?) -> Bool {
        guard !region.facesUp, !region.isHorizontalDown else {
            return false
        }
        if let floor, region.centre.y < floor - WallRules.belowFloor {
            return false
        }
        guard let reference else {
            return true
        }
        let own = SIMD2(region.normal.x, region.normal.z)
        let main = SIMD2(reference.direction.x, reference.direction.z)
        guard simd_length(own) > 1e-3, simd_length(main) > 1e-3 else {
            return true
        }
        return simd_dot(simd_normalize(own), simd_normalize(main)) >= sideCosine
    }

    /// A downward region (flat or sloped) whose lowest point is far above the phone: the ceiling.
    /// A roof on the wall starts within reach.
    private static func isAboveReach(_ region: SurfelRegion, phone: Float?) -> Bool {
        guard let phone, region.normal.y < CoverageRules.facingDownBelow else {
            return false
        }
        return region.lowest >= phone + WallRules.ceilingAbovePhone
    }

    /// A horizontal downward region below the floor, or, while the phone's height is unknown,
    /// at the wall's top or above it.
    private static func isCeiling(_ region: SurfelRegion, top: Float?, floor: Float?, phone: Float?) -> Bool {
        if let floor, region.centre.y < floor {
            return true
        }
        guard phone == nil, let top else {
            return false
        }
        return region.centre.y >= top - WallRules.ceilingMargin
    }

    private static func makeSegments(
        _ surfaces: [SurfelRegion], assignment: [SurfelKey: Int], surfels: [SurfelKey: Surfel],
        reference: ReferencePlane?
    ) -> [WallSegment] {
        var areas = [Float](repeating: 0, count: surfaces.count)
        for (key, index) in assignment {
            areas[index] += surfels[key]?.area ?? 0
        }
        return surfaces.enumerated().map { index, region in
            WallSegment(
                id: index, kind: kind(of: region, reference: reference), normal: region.normal,
                centre: region.centre, area: areas[index])
        }
    }

    static func kind(of region: SurfelRegion, reference: ReferencePlane?) -> WallSurfaceKind {
        if region.normal.y < CoverageRules.facingDownBelow {
            return .overhang
        }
        guard let reference else {
            return .wall
        }
        let own = SIMD2(region.normal.x, region.normal.z)
        let main = SIMD2(reference.direction.x, reference.direction.z)
        guard simd_length(own) > 1e-3, simd_length(main) > 1e-3,
              simd_dot(simd_normalize(own), simd_normalize(main)) < cos(Float.pi / 4)
        else {
            return .wall
        }
        return simd_dot(region.centre - reference.origin, reference.right) < 0 ? .leftSideWall : .rightSideWall
    }
}

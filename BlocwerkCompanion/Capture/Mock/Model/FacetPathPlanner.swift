import simd

/// A camera path for any faceted wall, filmed like a hand-held capture: a wide pass first, then
/// each facet in rows straight on and turned left and right, close-ups of the main wall, the
/// phone between crouching and arms up.
enum FacetPathPlanner {
    static let phoneHeights: ClosedRange<Float> = 0.25...2.4
    static let distance: Float = 1.4
    static let closeUp: Float = 0.75
    static let rowSpacing: Float = 1.0
    static let turn: Float = 0.8
    static let speed: Float = 0.8

    static func overview(for facets: [ModelFacet], textures: [ModelTexture]) -> simd_float4x4 {
        guard let main = facets.first, let texture = textures.first else {
            return MockCameraPath.overview
        }
        let centre = main.point(a: mid(texture.aRange), b: mid(texture.bRange))
        let back = SIMD3<Float>(main.normal.x, 0, main.normal.z)
        let eye = SIMD3<Float>(centre.x, 1.6, centre.z) + simd_normalize(back) * 3.4
        return CameraPose.lookAt(from: eye, to: centre)
    }

    static func path(
        for facets: [ModelFacet], textures: [ModelTexture], scene triangles: [ColoredTriangle],
        framesPerSecond: Double = 10
    ) -> MockCameraPath {
        let room = Room(triangles: triangles, outward: facets.first.map { horizontal($0.normal) } ?? [0, 0, 1])
        var sweeps: [PathLeg] = []
        if let main = facets.first, let texture = textures.first {
            sweeps.append(sweep(main, texture, b: mid(texture.bRange), distance: 2.6, turn: 0, room: room))
        }
        for (facet, texture) in zip(facets, textures) {
            sweeps += rows(facet, texture, room: room)
        }
        if let main = facets.first, let texture = textures.first {
            for b in stride(from: texture.bRange.lowerBound + 0.5, to: texture.bRange.upperBound, by: 1.2) {
                sweeps.append(sweep(main, texture, b: b, distance: closeUp, turn: 0, room: room))
            }
        }
        let start = overview(for: facets, textures: textures).columns.3
        let first = PathLeg(
            from: SIMD3(start.x, start.y, start.z), to: sweeps[0].from,
            lookFrom: sweeps[0].lookFrom, lookTo: sweeps[0].lookFrom, duration: 2)
        return MockCameraPath(legs: [first] + joined(sweeps), framesPerSecond: framesPerSecond)
    }

    /// Straight on along every row, turned both ways on every other row.
    private static func rows(_ facet: ModelFacet, _ texture: ModelTexture, room: Room) -> [PathLeg] {
        let start = texture.bRange.lowerBound + 0.3
        let rows = Array(stride(from: start, through: texture.bRange.upperBound - 0.1, by: rowSpacing))
        return rows.enumerated().flatMap { index, b -> [PathLeg] in
            let straight = sweep(facet, texture, b: b, distance: distance, turn: 0, room: room, reversed: index % 2 == 1)
            guard index % 2 == 0 || rows.count == 1 else {
                return [straight]
            }
            return [
                straight,
                sweep(facet, texture, b: b + rowSpacing / 2, distance: distance, turn: turn, room: room, reversed: true),
                sweep(facet, texture, b: b + rowSpacing / 2, distance: distance, turn: -turn, room: room),
            ]
        }
    }

    /// Along the facet at height `b`, `distance` out along the normal, turned by moving the
    /// phone `turn` metres sideways while it keeps aiming at the row.
    private static func sweep(
        _ facet: ModelFacet, _ texture: ModelTexture, b: Float, distance: Float, turn: Float, room: Room,
        reversed: Bool = false
    ) -> PathLeg {
        let a0 = texture.aRange.lowerBound + 0.2
        let a1 = max(texture.aRange.upperBound - 0.2, a0 + 0.1)
        let (from, to) = reversed ? (a1, a0) : (a0, a1)
        let start = facet.point(a: from, b: b)
        let end = facet.point(a: to, b: b)
        return PathLeg(
            from: room.eye(start, facet, distance, turn), to: room.eye(end, facet, distance, turn),
            lookFrom: start, lookTo: end, duration: Double(simd_distance(start, end) / speed) + 1)
    }

    private static func joined(_ sweeps: [PathLeg]) -> [PathLeg] {
        var legs: [PathLeg] = []
        for (index, sweep) in sweeps.enumerated() {
            if index > 0 {
                legs.append(.move(from: sweeps[index - 1], to: sweep, duration: 1.5))
            }
            legs.append(sweep)
        }
        return legs
    }

    static func horizontal(_ vector: SIMD3<Float>) -> SIMD3<Float> {
        let flat = SIMD3<Float>(vector.x, 0, vector.z)
        return simd_length(flat) > 1e-3 ? simd_normalize(flat) : SIMD3(0, 0, 1)
    }

    private static func mid(_ range: ClosedRange<Float>) -> Float {
        (range.lowerBound + range.upperBound) / 2
    }
}

import simd

/// Closes a cut hold into one body, without touching what was measured. The rim, the largest opening seen from the
/// front that comes down to the wall, gets a short wall down to the plane and a flat back on it (`HoldBack`). A part
/// that was cut off along a crease is part of that rim. Every other opening, a bolt hole or a gap of the computation,
/// is filled where it is (`HolePatch`).
enum HoldClosing {
    /// An opening that comes no nearer to the wall than this is not the rim. The cut is at most 12 mm up.
    private static let highestRim: Float = 0.0125

    /// - Parameter mesh: in the hold's own axes, the wall at z = 0.
    /// - Returns: the added triangles, none for a hold that is closed already. Nil where no sound body comes of it: the
    ///   hold then stays as it was.
    static func closing(of mesh: HoldMesh) -> HoldMesh? {
        guard mesh.triangleCount > 0, mesh.positions.allSatisfy(isSound) else {
            return nil
        }
        let open = OpenEdges(mesh)
        let rim = rim(of: open.loops, in: mesh)
        // An outer opening that stays far from the wall is not the rim: a patch over it would be a lid in the air.
        guard rim != nil || !open.loops.contains(where: { signedArea($0.points.map { mesh.positions[$0] }) > 0 })
        else {
            return nil
        }
        var added = HoldMesh()
        for (index, loop) in open.loops.enumerated() {
            let part = index == rim
                ? HoldBack.closing(loop, of: mesh)
                : HolePatch.closing(loop, of: mesh, taken: open.edges)
            guard let part else {
                return nil
            }
            added.append(part)
        }
        let isSound = ClosedBody.holds(mesh, added) && !HoldCrossings.exist(measured: mesh, added: added)
        return isSound ? added : nil
    }

    private static func rim(of loops: [OpenEdges.Loop], in mesh: HoldMesh) -> Int? {
        let candidates = loops.enumerated().filter { _, loop in
            loop.points.contains { mesh.positions[$0].z < highestRim }
        }
        let areas = candidates.map { ($0.offset, signedArea($0.element.points.map { mesh.positions[$0] })) }
        // Positive: the opening is the outside of the surface as the front sees it, not a hole in it.
        return areas.filter { $0.1 > 0 }.max { $0.1 < $1.1 }?.0
    }

    /// Of the outline on the wall, in square metres; above zero where it runs against the clock seen from the front.
    static func signedArea(_ points: [SIMD3<Float>]) -> Float {
        points.indices.reduce(0) { sum, index in
            let (a, b) = (points[index], points[(index + 1) % points.count])
            return sum + (a.x * b.y - b.x * a.y) / 2
        }
    }

    private static func isSound(_ point: SIMD3<Float>) -> Bool {
        point.x.isFinite && point.y.isFinite && point.z.isFinite
    }
}

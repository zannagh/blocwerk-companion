import simd

/// A flat outline that runs against the clock, as triangles.
enum PolygonTriangles {
    /// Twice the area below which an ear has none, in square metres.
    private static let flat: Float = 1e-11

    /// - Returns: corner numbers, turning as the outline does; nil for an outline that crosses itself or has no area.
    static func of(_ outline: [SIMD2<Float>]) -> [SIMD3<Int>]? {
        // A point twice in a row is one point of the outline, by the measure the mesh's points have.
        let places = MeshPieces.places(of: outline.map { SIMD3($0.x, $0.y, 0) })
        var left = outline.indices.filter { places[$0] != places[($0 + 1) % outline.count] }
        var triangles: [SIMD3<Int>] = []
        var index = 0
        var tried = 0
        while left.count > 3 {
            let count = left.count
            let ear = SIMD3(left[(index + count - 1) % count], left[index % count], left[(index + 1) % count])
            if isEar(ear, among: left, of: outline) {
                triangles.append(ear)
                left.remove(at: index % count)
                tried = 0
            } else {
                index += 1
                tried += 1
            }
            index %= left.count
            guard tried <= left.count else {
                return nil
            }
        }
        guard left.count == 3 else {
            return nil
        }
        return triangles + [SIMD3(left[0], left[1], left[2])]
    }

    /// The points of the edges that cross another edge of the outline.
    static func crossings(in outline: [SIMD2<Float>]) -> Set<Int> {
        var found: Set<Int> = []
        let count = outline.count
        for first in 0..<count {
            for second in stride(from: first + 2, to: count, by: 1) where (second + 1) % count != first {
                let (a, b) = (outline[first], outline[(first + 1) % count])
                let (c, d) = (outline[second], outline[(second + 1) % count])
                if turn(a, b, c) * turn(a, b, d) < 0, turn(c, d, a) * turn(c, d, b) < 0 {
                    found.formUnion([first, (first + 1) % count, second, (second + 1) % count])
                }
            }
        }
        return found
    }

    private static func turn(_ a: SIMD2<Float>, _ b: SIMD2<Float>, _ c: SIMD2<Float>) -> Float {
        (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
    }

    /// A corner that turns left with no other point in or on its triangle.
    private static func isEar(_ ear: SIMD3<Int>, among left: [Int], of outline: [SIMD2<Float>]) -> Bool {
        let (a, b, c) = (outline[ear.x], outline[ear.y], outline[ear.z])
        guard turn(a, b, c) > flat else {
            return false
        }
        return !left.contains { index in
            guard index != ear.x, index != ear.y, index != ear.z else {
                return false
            }
            let point = outline[index]
            return turn(a, b, point) >= -flat && turn(b, c, point) >= -flat && turn(c, a, point) >= -flat
        }
    }
}

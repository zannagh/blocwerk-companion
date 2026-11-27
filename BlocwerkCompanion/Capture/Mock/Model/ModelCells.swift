import simd

/// Cuts textured facets into 10 cm cells where the mask shows surface.
enum ModelCells {
    static func triangles(facet: ModelFacet, texture: ModelTexture, index: Int) -> [ColoredTriangle] {
        let size = ModelScene.cellSize
        var result: [ColoredTriangle] = []
        var b = texture.bRange.lowerBound
        while b < texture.bRange.upperBound {
            var a = texture.aRange.lowerBound
            let b1 = min(b + size, texture.bRange.upperBound)
            while a < texture.aRange.upperBound {
                let a1 = min(a + size, texture.aRange.upperBound)
                if texture.isSurface(texture.uv(a: (a + a1) / 2, b: (b + b1) / 2)) {
                    result += cell(facet: facet, texture: texture, index: index, a: a...a1, b: b...b1)
                }
                a = a1
            }
            b = b1
        }
        return result
    }

    /// A grey floor under everything, a metre wider all round. It is not wall.
    static func floor(around triangles: [ColoredTriangle]) -> [ColoredTriangle] {
        let points = triangles.flatMap { [$0.triangle.a, $0.triangle.b, $0.triangle.c] }
        guard let first = points.first else {
            return []
        }
        let low = points.reduce(first, simd_min) - SIMD3(1, 0, 1)
        let high = points.reduce(first, simd_max) + SIMD3(1, 0, 3)
        let y = low.y
        let corners: [SIMD3<Float>] = [[low.x, y, low.z], [low.x, y, high.z], [high.x, y, high.z], [high.x, y, low.z]]
        let colour = SIMD3<Float>(0.2, 0.22, 0.28)
        return [(0, 1, 2), (0, 2, 3)].map { i, j, k in
            ColoredTriangle(
                triangle: SurfaceTriangle(a: corners[i], b: corners[j], c: corners[k]), color: colour, isWall: false)
        }
    }

    private static func cell(
        facet: ModelFacet, texture: ModelTexture, index: Int, a: ClosedRange<Float>, b: ClosedRange<Float>
    ) -> [ColoredTriangle] {
        let corners = [(a.lowerBound, b.lowerBound), (a.upperBound, b.lowerBound), (a.upperBound, b.upperBound), (a.lowerBound, b.upperBound)]
        let points = corners.map { facet.point(a: $0.0, b: $0.1) }
        let uvs = corners.map { texture.uv(a: $0.0, b: $0.1) }
        let colour = SIMD3<Float>(0.8, 0.7, 0.55)
        return [(0, 1, 2), (0, 2, 3)].map { i, j, k in
            ColoredTriangle(
                triangle: SurfaceTriangle(a: points[i], b: points[j], c: points[k]), color: colour,
                texture: TextureRef(index: index, a: uvs[i], b: uvs[j], c: uvs[k]))
        }
    }
}

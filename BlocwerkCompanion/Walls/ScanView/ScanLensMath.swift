import simd

/// The maths of the 3D magnifier (the web's `scan-lens-math.js`): a photo pixel to a ray in the wall's world (mm),
/// where the ray meets the mesh, and whether the photo's camera fits the wall well enough there.
enum ScanLensMath {
    /// The undistorted direction (camera axes, z = 1) the photo pixel looks along.
    static func pixelToCamera(_ camera: ScanViewCamera, _ px: Double, _ py: Double) -> SIMD2<Double> {
        let xd = (px - camera.cx) / camera.f, yd = (py - camera.cy) / camera.f
        var x = xd, y = yd
        for _ in 0..<12 {
            let q = x * x + y * y, s = 1 + camera.k1 * q + camera.k2 * q * q
            x = xd / s
            y = yd / s
        }
        return SIMD2(x, y)
    }

    /// The photo pixel showing a world point, or nil behind the camera.
    static func worldToPixel(_ camera: ScanViewCamera, _ p: SIMD3<Double>) -> SIMD2<Double>? {
        let c = rotation(camera) * p + translation(camera)
        guard c.z > 1e-6 else {
            return nil
        }
        let u = c.x / c.z, v = c.y / c.z, q = u * u + v * v, s = 1 + camera.k1 * q + camera.k2 * q * q
        return SIMD2(camera.f * s * u + camera.cx, camera.f * s * v + camera.cy)
    }

    static func photoRay(_ camera: ScanViewCamera, _ px: Double, _ py: Double) -> ScanRay {
        let xy = pixelToCamera(camera, px, py)
        let back = rotation(camera).transpose
        return ScanRay(origin: eye(camera), direction: simd_normalize(back * SIMD3(xy.x, xy.y, 1)))
    }

    /// Where the photo was taken, in world mm.
    static func eye(_ camera: ScanViewCamera) -> SIMD3<Double> {
        -(rotation(camera).transpose * translation(camera))
    }

    /// Row-major `r` as a matrix that maps world to camera axes.
    static func rotation(_ camera: ScanViewCamera) -> simd_double3x3 {
        let r = camera.r
        return simd_double3x3(rows: [SIMD3(r[0], r[1], r[2]), SIMD3(r[3], r[4], r[5]), SIMD3(r[6], r[7], r[8])])
    }

    static func translation(_ camera: ScanViewCamera) -> SIMD3<Double> {
        SIMD3(camera.t[0], camera.t[1], camera.t[2])
    }

    /// How far along the ray it enters the box, or nil when it misses.
    static func boxEntry(_ ray: ScanRay, _ low: SIMD3<Double>, _ high: SIMD3<Double>) -> Double? {
        var near = 0.0, far = Double.infinity
        for i in 0..<3 {
            let o = ray.origin[i], d = ray.direction[i]
            if abs(d) < 1e-12 {
                if o < low[i] || o > high[i] {
                    return nil
                }
            } else {
                let a = (low[i] - o) / d, b = (high[i] - o) / d
                near = max(near, min(a, b))
                far = min(far, max(a, b))
            }
        }
        return near <= far ? near : nil
    }

    /// The pieces whose box the ray passes through, nearest first.
    static func chunksAlong(_ ray: ScanRay, _ chunks: [ScanViewChunk]) -> [(chunk: ScanViewChunk, distance: Double)] {
        chunks.compactMap { chunk in boxEntry(ray, chunk.low, chunk.high).map { (chunk, $0) } }
            .sorted { $0.distance < $1.distance }
    }

    /// The pieces whose box comes within `radius` mm of the point.
    static func chunksNear(_ point: SIMD3<Double>, _ chunks: [ScanViewChunk], radius: Double) -> [ScanViewChunk] {
        chunks.filter { simd_length(simd_max(simd_max($0.low - point, point - $0.high), .zero)) <= radius }
    }

    /// The first hit of the ray on the pieces `load` gives, loading them nearest first and only while one could still
    /// lie in front of the best hit; nil when it meets none.
    static func firstHit(
        _ ray: ScanRay, _ chunks: [ScanViewChunk], load: (ScanViewChunk) async throws -> ScanMeshPiece
    ) async rethrows -> Double? {
        var best: Double?
        for (chunk, distance) in chunksAlong(ray, chunks) {
            if let best, distance > best {
                break
            }
            if let hit = await hit(try await load(chunk), ray), hit < (best ?? .infinity) {
                best = hit
            }
        }
        return best
    }

    /// A ray against a piece's triangles, off the main thread.
    @concurrent
    static func hit(_ piece: ScanMeshPiece, _ ray: ScanRay) async -> Double? {
        piece.hit(ray)
    }

    /// The 3D view may show at the pixel: it lies on a face that allows it and no other face comes into its square of
    /// `span` photo pixels.
    static func lensAllowed(_ faces: [ScanViewFace]?, _ px: Double, _ py: Double, span: Double) -> Bool {
        let list = faces ?? []
        let point = SIMD2(px, py)
        return list.contains { $0.lens && inside($0.outline, point) }
            && !list.contains { !$0.lens && touchesSquare($0.outline, point, half: span / 2) }
    }

    static func inside(_ outline: [[Double]], _ p: SIMD2<Double>) -> Bool {
        var odd = false
        for i in outline.indices {
            let a = outline[i], b = outline[(i + 1) % outline.count]
            if (a[1] > p.y) != (b[1] > p.y), p.x < (b[0] - a[0]) * (p.y - a[1]) / (b[1] - a[1]) + a[0] {
                odd.toggle()
            }
        }
        return odd
    }

    private static func touchesSquare(_ outline: [[Double]], _ p: SIMD2<Double>, half: Double) -> Bool {
        inside(outline, p) || outline.indices.contains { i in
            let a = outline[i], b = outline[(i + 1) % outline.count]
            let edge = ScanRay(origin: SIMD3(a[0], a[1], 0), direction: SIMD3(b[0] - a[0], b[1] - a[1], 0))
            let entry = boxEntry(edge, SIMD3(p.x - half, p.y - half, 0), SIMD3(p.x + half, p.y + half, 0))
            return entry.map { $0 <= 1 } ?? false
        }
    }
}

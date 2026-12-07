import Foundation
import simd

/// The boulder's marked holds in the 3D magnifier (the web's `scan-lens-marks.js`): each outline point is cast from
/// the photo's camera onto the loaded mesh pieces, so the marks tilt with the mesh. A point that meets no piece stays
/// on its ray at the spot's depth: the photo magnifier showed the mark, so the 3D one does too.
enum ScanLensMarks {
    /// The marks of a boulder's holds, in pixels of the photo the scan was made for (`crop`: where the shown photo lies
    /// in it, as shares). Outlines are smoothed as the photo overlay draws them; a hold without one is a 24-gon.
    static func marks(
        holds: [HoldsDocumentHold], roles: [UUID: HoldRole], panel: ScanViewPanel, crop: CGRect
    ) -> [ScanLensMark<SIMD2<Double>>] {
        let w = Double(panel.width), h = Double(panel.height)
        return holds.map { hold in
            let toPhoto = { (dx: Double, dy: Double) in
                SIMD2((crop.minX + (hold.x + dx) * crop.width) * w, (crop.minY + (hold.y + dy) * crop.height) * h)
            }
            var rings: [[DocumentPoint]]
            if let shape = hold.shape, shape.count >= 3 {
                rings = [HoldOutline.chaikin(shape)] + (hold.holes ?? []).filter { $0.count >= 3 }.map { HoldOutline.chaikin($0) }
            } else {
                rings = [(0..<24).map { i in
                    let a = Double(i) / 24 * 2 * .pi
                    return DocumentPoint(dx: cos(a) * hold.radius, dy: sin(a) * hold.radius)
                }]
            }
            return ScanLensMark(
                colour: BoulderHoldColors.outline(roles[hold.id] ?? HoldRole(kind: .normal, usage: .handAndFoot)),
                plain: hold.isVirtual || hold.kept,
                rings: rings.map { $0.map { toPhoto($0.dx, $0.dy) } })
        }
    }

    /// The marks with a point within `reach` photo pixels of `at`.
    static func near(
        _ marks: [ScanLensMark<SIMD2<Double>>], _ at: SIMD2<Double>, reach: Double
    ) -> [ScanLensMark<SIMD2<Double>>] {
        marks.filter { mark in
            mark.rings.contains { ring in ring.contains { abs($0.x - at.x) <= reach && abs($0.y - at.y) <= reach } }
        }
    }

    /// The marks with every point moved into the world: where its photo ray first meets `pieces`, else at the
    /// spot's distance from the camera. `cache` keeps the points found on the mesh before, by photo pixel, and the
    /// ones that met none, for the same set of pieces only (other pieces may be hit there).
    static func place(
        _ marks: [ScanLensMark<SIMD2<Double>>], camera: ScanViewCamera,
        pieces: [(chunk: ScanViewChunk, piece: ScanMeshPiece)], spot: SIMD3<Double>,
        cache: inout ScanLensMarkCache
    ) -> [ScanLensMark<SIMD3<Double>>] {
        let depth = simd_distance(spot, ScanLensMath.eye(camera))
        let chunks = pieces.map(\.chunk)
        let set = chunks.map(\.sha).sorted().joined(separator: ";")
        var bySha: [String: ScanMeshPiece] = [:]
        for entry in pieces {
            bySha[entry.chunk.sha] = entry.piece
        }
        func cast(_ p: SIMD2<Double>) -> SIMD3<Double> {
            let key = SIMD2((p.x * 10).rounded() / 10, (p.y * 10).rounded() / 10)
            if let known = cache.hits[key] {
                return known
            }
            let ray = ScanLensMath.photoRay(camera, p.x, p.y)
            let miss = "\(set)|\(key.x),\(key.y)"
            if cache.misses.contains(miss) {
                return ray.at(depth)
            }
            var best: Double?
            for (chunk, distance) in ScanLensMath.chunksAlong(ray, chunks) {
                if let best, distance > best {
                    break
                }
                if let hit = bySha[chunk.sha]?.hit(ray), hit < (best ?? .infinity) {
                    best = hit
                }
            }
            let point = ray.at(best ?? depth)
            if best != nil {
                cache.hits[key] = point
            } else {
                cache.misses.insert(miss)
            }
            return point
        }
        return marks.map { ScanLensMark(colour: $0.colour, plain: $0.plain, rings: $0.rings.map { $0.map(cast) }) }
    }

    /// `place` off the main thread; gives the placed marks and the grown cache back.
    @concurrent
    static func placed(
        _ marks: [ScanLensMark<SIMD2<Double>>], camera: ScanViewCamera,
        pieces: [(chunk: ScanViewChunk, piece: ScanMeshPiece)], spot: SIMD3<Double>, cache: ScanLensMarkCache
    ) async -> ([ScanLensMark<SIMD3<Double>>], ScanLensMarkCache) {
        var grown = cache
        let marks = place(marks, camera: camera, pieces: pieces, spot: spot, cache: &grown)
        return (marks, grown)
    }
}

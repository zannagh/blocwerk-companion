import CoreGraphics
import Foundation
import Testing
import simd
@testable import Blocwerk

struct ScanLensTests {
    /// Looking straight down +z from the origin; the photo is 1000 x 800 px.
    private func camera(k1: Double = 0, faces: [ScanViewFace]? = nil) -> ScanViewCamera {
        ScanViewCamera(f: 1000, cx: 500, cy: 400, k1: k1, k2: 0, r: [1, 0, 0, 0, 1, 0, 0, 0, 1], t: [0, 0, 0], faces: faces)
    }

    /// A square of two triangles at z = 2000 from -1000 to 1000 on x and y, in `BWM1`.
    private func plane() throws -> ScanMeshPiece {
        var data = Data()
        func u16(_ v: UInt16) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
        func u32(_ v: UInt32) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
        func f32(_ v: Float) { u32(v.bitPattern) }
        data.append(contentsOf: [0x42, 0x57, 0x4D, 0x31])
        u32(4)
        u32(6)
        [-1000, -1000, 2000].forEach { f32($0) }
        [2000, 2000, 1].forEach { f32($0) }
        for (x, y) in [(0, 0), (65535, 0), (65535, 65535), (0, 65535)] as [(UInt16, UInt16)] {
            [x, y, 0, 0].forEach(u16)
        }
        for (u, v) in [(0, 0), (65535, 0), (65535, 65535), (0, 65535)] as [(UInt16, UInt16)] {
            [u, v].forEach(u16)
        }
        [0, 1, 2, 0, 2, 3].forEach { u16($0) }
        return try ScanMeshPiece(data: data)
    }

    private let chunk = ScanViewChunk(sha: "p", min: [-1000, -1000, 2000], max: [1000, 1000, 2001])

    @Test func aPixelsRayComesBackToThePixel() {
        let cam = camera(k1: -0.05)
        let ray = ScanLensMath.photoRay(cam, 900, 100)
        let back = ScanLensMath.worldToPixel(cam, ray.at(3000))
        #expect(back.map { simd_distance($0, SIMD2(900, 100)) < 1e-3 } == true)
    }

    @Test func aPieceIsReadAndHit() throws {
        let piece = try plane()
        #expect(piece.positions[2] == SIMD3(1000, 1000, 2000))
        #expect(piece.uvs[3] == SIMD2(0, 1))
        #expect(piece.hit(ScanLensMath.photoRay(camera(), 500, 400)).map { abs($0 - 2000) < 1e-3 } == true)
        #expect(piece.hit(ScanRay(origin: .zero, direction: SIMD3(0, 0, -1))) == nil)
    }

    @Test func aCutOffPieceIsRefused() {
        let bytes: [UInt8] = [0x42, 0x57, 0x4D, 0x31] + [UInt8](repeating: 1, count: 40)
        #expect(throws: ScanMeshReadError.self) { try ScanMeshPiece(data: Data(bytes)) }
    }

    @Test func theLensNeedsAFittingFaceAndNoBadOneNearby() {
        let good = ScanViewFace(id: "0", errorPx: 1.2, outline: [[0, 0], [600, 0], [600, 800], [0, 800]])
        let bad = ScanViewFace(id: "1", errorPx: 9, outline: [[600, 0], [1000, 0], [1000, 800], [600, 800]])
        #expect(ScanLensMath.lensAllowed([good, bad], 200, 400, span: 100))
        #expect(!ScanLensMath.lensAllowed([good, bad], 580, 400, span: 100))
        #expect(!ScanLensMath.lensAllowed([good, bad], 800, 400, span: 100))
        #expect(!ScanLensMath.lensAllowed(nil, 200, 400, span: 100))
    }

    @Test func marksLandOnTheMeshOrKeepTheSpotsDepth() throws {
        let cam = camera(), spot = SIMD3(0.0, 0, 2000)
        // One point over the plane, one far off it (x 3000 mm at 2000 mm depth is outside the square).
        let mark = ScanLensMark(colour: 0xFF0000, plain: false, rings: [[SIMD2(600.0, 400), SIMD2(2000.0, 400)]])
        var cache = ScanLensMarkCache()
        let placed = ScanLensMarks.place([mark], camera: cam, pieces: [(chunk, try plane())], spot: spot, cache: &cache)
        let on = placed[0].rings[0][0], off = placed[0].rings[0][1]
        #expect(simd_distance(on, SIMD3(200, 0, 2000)) < 1e-3)
        #expect(abs(simd_length(off) - 2000) < 1e-6)
        #expect(simd_distance(ScanLensMath.worldToPixel(cam, off)!, SIMD2(2000, 400)) < 1e-6)
        #expect(cache.hits.count == 1)
        #expect(cache.misses.count == 1)
        // Placed again from the cache alone (no pieces would hit now), the points stay where they were.
        let again = ScanLensMarks.place([mark], camera: cam, pieces: [(chunk, try plane())], spot: spot, cache: &cache)
        #expect(again[0].rings[0] == placed[0].rings[0])
    }

    @Test func marksNearKeepsOnlyThoseInReach() {
        let close = ScanLensMark(colour: 0, plain: false, rings: [[SIMD2(110.0, 100)]])
        let far = ScanLensMark(colour: 0, plain: false, rings: [[SIMD2(400.0, 100)]])
        #expect(ScanLensMarks.near([close, far], SIMD2(100, 100), reach: 50).count == 1)
    }
}

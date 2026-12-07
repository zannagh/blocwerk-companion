import Foundation
import simd

/// One piece of the scan mesh in the `BWM1` format: a 36-byte header (magic, vertex and index counts, the box's
/// origin and size as floats), per vertex x, y, z (and padding) as 16-bit shares of the box, then u, v as 16-bit
/// shares of the texture, then 16-bit triangle indices.
struct ScanMeshPiece: Sendable {
    let positions: [SIMD3<Float>]
    /// 0…1, v down the texture.
    let uvs: [SIMD2<Float>]
    let indices: [UInt16]

    private static let header = 36

    init(data: Data) throws {
        let bytes = [UInt8](data)
        let h = Self.header
        guard bytes.count >= h, Self.u32be(bytes, 0) == 0x4257_4D31 else {
            throw ScanMeshReadError.notAPiece
        }
        let vertices = Int(Self.u32le(bytes, 4)), count = Int(Self.u32le(bytes, 8))
        guard bytes.count == h + vertices * 12 + count * 2 else {
            throw ScanMeshReadError.cutOff
        }
        let origin = SIMD3(Self.f32(bytes, 12), Self.f32(bytes, 16), Self.f32(bytes, 20))
        let size = SIMD3(Self.f32(bytes, 24), Self.f32(bytes, 28), Self.f32(bytes, 32))
        positions = (0..<vertices).map { v in
            let at = h + v * 8
            return origin + SIMD3(Self.share(bytes, at), Self.share(bytes, at + 2), Self.share(bytes, at + 4)) * size
        }
        uvs = (0..<vertices).map { v in
            let at = h + vertices * 8 + v * 4
            return SIMD2(Self.share(bytes, at), Self.share(bytes, at + 2))
        }
        indices = (0..<count).map { i in UInt16(Self.u16le(bytes, h + vertices * 12 + i * 2)) }
        guard indices.allSatisfy({ Int($0) < vertices }) else {
            throw ScanMeshReadError.badIndex
        }
    }

    /// How far along the ray it first meets a triangle (either side), or nil.
    func hit(_ ray: ScanRay) -> Double? {
        var best: Double?
        let d = ray.direction, o = ray.origin
        for i in stride(from: 0, to: indices.count - 2, by: 3) {
            let a = SIMD3<Double>(positions[Int(indices[i])])
            let e1 = SIMD3<Double>(positions[Int(indices[i + 1])]) - a
            let e2 = SIMD3<Double>(positions[Int(indices[i + 2])]) - a
            let p = simd_cross(d, e2), det = simd_dot(e1, p)
            if abs(det) < 1e-9 {
                continue
            }
            let s = o - a, u = simd_dot(s, p) / det
            if u < 0 || u > 1 {
                continue
            }
            let q = simd_cross(s, e1), v = simd_dot(d, q) / det, t = simd_dot(e2, q) / det
            if v >= 0, u + v <= 1, t > 0, t < (best ?? .infinity) {
                best = t
            }
        }
        return best
    }

    private static func u16le(_ b: [UInt8], _ at: Int) -> UInt32 {
        UInt32(b[at]) | UInt32(b[at + 1]) << 8
    }

    private static func u32le(_ b: [UInt8], _ at: Int) -> UInt32 {
        u16le(b, at) | u16le(b, at + 2) << 16
    }

    private static func u32be(_ b: [UInt8], _ at: Int) -> UInt32 {
        UInt32(b[at]) << 24 | UInt32(b[at + 1]) << 16 | UInt32(b[at + 2]) << 8 | UInt32(b[at + 3])
    }

    private static func f32(_ b: [UInt8], _ at: Int) -> Float {
        Float(bitPattern: u32le(b, at))
    }

    private static func share(_ b: [UInt8], _ at: Int) -> Float {
        Float(u16le(b, at)) / 65535
    }
}

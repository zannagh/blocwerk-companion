// Writes the small synthetic capture package the replay tests run on (TestFixtures/scan-replay-mini):
// a wall with a 30° overhang above it, a side wall, floor and ceiling, filmed along a scripted path
// (a far pass, two close passes from the sides, one from low down), with exact depth maps.
// No real scan data goes into it. Usage: swift scripts/make-replay-fixture.swift <output dir>
import CoreGraphics
import Foundation
import ImageIO
import simd
import UniformTypeIdentifiers

struct Quad {
    var corners: [SIMD3<Float>]
    var normal: SIMD3<Float> { simd_normalize(simd_cross(corners[1] - corners[0], corners[2] - corners[0])) }

    /// Distance along the ray to the quad, if it hits it.
    func hit(origin: SIMD3<Float>, direction: SIMD3<Float>) -> Float? {
        let n = normal
        let denominator = simd_dot(direction, n)
        guard abs(denominator) > 1e-6 else { return nil }
        let t = simd_dot(corners[0] - origin, n) / denominator
        guard t > 0 else { return nil }
        let p = origin + direction * t
        for i in 0..<4 {
            let a = corners[i], b = corners[(i + 1) % 4]
            if simd_dot(simd_cross(b - a, p - a), n) < -1e-5 { return nil }
        }
        return t
    }
}

let quads = [
    Quad(corners: [[-2, -1.4, -2], [2, -1.4, -2], [2, 0.6, -2], [-2, 0.6, -2]]),
    Quad(corners: [[-2, 0.6, -2], [2, 0.6, -2], [2, 2, -1.19], [-2, 2, -1.19]]),
    Quad(corners: [[-2, -1.4, 0.5], [-2, -1.4, -2], [-2, 2, -2], [-2, 2, 0.5]]),
    Quad(corners: [[-2, -1.4, 0.5], [2, -1.4, 0.5], [2, -1.4, -2], [-2, -1.4, -2]]),
    Quad(corners: [[-2, 2.6, -2], [2, 2.6, -2], [2, 2.6, 0.5], [-2, 2.6, 0.5]]),
]

let width = 3840, height = 2160, fx: Float = 2550
let depthWidth = 48, depthHeight = 27

func lookAt(_ position: SIMD3<Float>, _ target: SIMD3<Float>) -> simd_float4x4 {
    let back = simd_normalize(position - target)
    let right = simd_normalize(simd_cross([0, 1, 0], back))
    let up = simd_cross(back, right)
    return simd_float4x4(columns: (SIMD4(right, 0), SIMD4(up, 0), SIMD4(back, 0), SIMD4(position, 1)))
}

/// The path: (camera position, aim) pairs, one per depth frame at 5 Hz.
func path() -> [(SIMD3<Float>, SIMD3<Float>)] {
    var poses: [(SIMD3<Float>, SIMD3<Float>)] = []
    for step in 0...14 {
        let x = -1.4 + Float(step) * 0.2
        poses.append(([x, 0, 1.2], [x, 0, -2]))
    }
    for (offset, z) in [(Float(-1.0), Float(-0.6)), (1.0, -0.6)] {
        for step in 0...14 {
            let x = -1.4 + Float(step) * 0.2
            poses.append(([x + offset, -0.2, z], [x, -0.3, -2]))
        }
    }
    for step in 0...14 {
        let x = -1.4 + Float(step) * 0.2
        poses.append(([x, -0.9, -0.4], [x, 1.2, -1.6]))
    }
    for step in 0...9 {
        let z = -0.2 - Float(step) * 0.15
        poses.append(([-0.8, 0, z], [-2, 0, z - 0.3]))
    }
    return poses
}

func depthMap(_ pose: simd_float4x4) -> [UInt16] {
    var values = [UInt16](repeating: 0, count: depthWidth * depthHeight)
    let scale = Float(width) / Float(depthWidth)
    let origin = SIMD3<Float>(pose.columns.3.x, pose.columns.3.y, pose.columns.3.z)
    for row in 0..<depthHeight {
        for column in 0..<depthWidth {
            let u = (Float(column) + 0.5) * scale, v = (Float(row) + 0.5) * scale
            let local = SIMD3<Float>((u - Float(width) / 2) / fx, -(v - Float(height) / 2) / fx, -1)
            let world = simd_normalize((pose * SIMD4(local, 0)).xyz)
            let hits = quads.compactMap { $0.hit(origin: origin, direction: world) }
            guard let t = hits.min() else { continue }
            // Depth along the viewing axis, as ARKit gives it.
            values[row * depthWidth + column] = UInt16(min(t * simd_length(local) > 0 ? t / simd_length(local) * 1000 : 0, 65535))
        }
    }
    return values
}

func png(_ values: [UInt16], bits: Int) -> Data {
    var bytes = Data()
    for value in values {
        if bits == 16 { bytes.append(UInt8(value >> 8)); bytes.append(UInt8(value & 0xFF)) } else { bytes.append(UInt8(value)) }
    }
    let provider = CGDataProvider(data: bytes as CFData)!
    let info = bits == 16 ? CGBitmapInfo.byteOrder16Big : CGBitmapInfo.byteOrderDefault
    let image = CGImage(width: depthWidth, height: depthHeight, bitsPerComponent: bits, bitsPerPixel: bits,
                        bytesPerRow: depthWidth * bits / 8, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: info,
                        provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    let output = NSMutableData()
    let destination = CGImageDestinationCreateWithData(output, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, image, nil)
    CGImageDestinationFinalize(destination)
    return output as Data
}

func ply() -> Data {
    var vertices: [SIMD3<Float>] = []
    var faces: [[UInt32]] = []
    for quad in quads {
        // Split each quad into a grid of 0.25 m cells, two triangles each.
        let a = quad.corners[0], b = quad.corners[1], d = quad.corners[3]
        let nu = max(Int((simd_distance(a, b) / 0.25).rounded(.up)), 1), nv = max(Int((simd_distance(a, d) / 0.25).rounded(.up)), 1)
        let base = UInt32(vertices.count)
        for j in 0...nv { for i in 0...nu {
            vertices.append(a + (b - a) * Float(i) / Float(nu) + (d - a) * Float(j) / Float(nv))
        } }
        for j in 0..<nv { for i in 0..<nu {
            let p = base + UInt32(j * (nu + 1) + i), q = p + 1, r = p + UInt32(nu + 1), s = r + 1
            faces.append([p, q, s]); faces.append([p, s, r])
        } }
    }
    var header = "ply\nformat binary_little_endian 1.0\nelement vertex \(vertices.count)\n"
    header += "property float x\nproperty float y\nproperty float z\nelement face \(faces.count)\n"
    header += "property list uchar uint vertex_indices\nproperty uchar classification\nend_header\n"
    var data = Data(header.utf8)
    for v in vertices { for c in [v.x, v.y, v.z] { withUnsafeBytes(of: c.bitPattern.littleEndian) { data.append(contentsOf: $0) } } }
    for f in faces {
        data.append(3)
        for i in f { withUnsafeBytes(of: i.littleEndian) { data.append(contentsOf: $0) } }
        data.append(0)
    }
    return data
}

extension SIMD4 where Scalar == Float { var xyz: SIMD3<Float> { SIMD3(x, y, z) } }

let out = URL(filePath: CommandLine.arguments[1])
for folder in ["depth", "confidence", "mesh"] {
    try FileManager.default.createDirectory(at: out.appending(path: folder), withIntermediateDirectories: true)
}
var frames: [[String: Any]] = []
var depth: [[String: Any]] = []
let confidence = png([UInt16](repeating: 2, count: depthWidth * depthHeight), bits: 8)
for (index, (position, target)) in path().enumerated() {
    let pose = lookAt(position, target)
    let t = 1000 + Double(index) * 0.2
    let flat = [pose.columns.0, pose.columns.1, pose.columns.2, pose.columns.3].flatMap { [$0.x, $0.y, $0.z, $0.w] }
    frames.append(["t": t, "segment": 0, "pose": flat, "tracking": "normal",
                   "intrinsics": ["fx": fx, "fy": fx, "cx": Float(width) / 2, "cy": Float(height) / 2],
                   "camera": ["exposureDurationSeconds": 0.002, "iso": 800]])
    let name = String(format: "f%06d.png", index)
    try png(depthMap(pose), bits: 16).write(to: out.appending(path: "depth/\(name)"))
    try confidence.write(to: out.appending(path: "confidence/\(name)"))
    depth.append(["t": t, "segment": 0, "file": "depth/\(name)", "confidenceFile": "confidence/\(name)",
                  "width": depthWidth, "height": depthHeight])
}
try ply().write(to: out.appending(path: "mesh/arkit.ply"))
let manifest: [String: Any] = ["schemaVersion": "blocwerk-scan/1", "synthetic": true, "frames": frames, "depth": depth,
                               "video": ["width": width, "height": height, "fps": 5], "mesh": ["file": "mesh/arkit.ply"]]
try JSONSerialization.data(withJSONObject: manifest, options: [.sortedKeys]).write(to: out.appending(path: "manifest.json"))
print("wrote \(frames.count) frames to \(out.path)")

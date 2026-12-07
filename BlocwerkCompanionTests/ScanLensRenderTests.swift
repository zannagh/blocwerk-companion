import Metal
import SceneKit
import Testing
import UIKit
import simd
@testable import Blocwerk

/// Renders the lens scene with SceneKit itself and checks it against `ScanLensScene.project` and the depth order, so
/// the OpenGL-style projection and SceneKit's depth (reverse-Z on Metal) cannot disagree unnoticed.
@MainActor
struct ScanLensRenderTests {
    private let camera = ScanViewCamera(
        f: 1000, cx: 500, cy: 400, k1: 0, k2: 0, r: [1, 0, 0, 0, 1, 0, 0, 0, 1], t: [0, 0, 0], faces: nil)

    /// A square at depth `z` from (x0, y0) to (x1, y1) mm, every corner on texture point (u, 0.5).
    private func quad(_ x0: Float, _ y0: Float, _ x1: Float, _ y1: Float, z: Float, u: Float) throws -> ScanMeshPiece {
        var data = Data()
        func u16(_ v: UInt16) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
        func u32(_ v: UInt32) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
        data.append(contentsOf: [0x42, 0x57, 0x4D, 0x31])
        u32(4)
        u32(6)
        [x0, y0, z, x1 - x0, y1 - y0, 1].forEach { u32($0.bitPattern) }
        for (x, y) in [(0, 0), (65535, 0), (65535, 65535), (0, 65535)] as [(UInt16, UInt16)] {
            [x, y, 0, 0].forEach(u16)
        }
        for _ in 0..<4 {
            [UInt16(u * 65535), 32767].forEach(u16)
        }
        [0, 1, 2, 0, 2, 3].forEach { u16($0) }
        return try ScanMeshPiece(data: data)
    }

    /// Red on the left half, blue on the right.
    private var texture: UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 4, height: 1), format: format).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2, height: 1))
            UIColor.blue.setFill()
            context.fill(CGRect(x: 2, y: 0, width: 2, height: 1))
        }
    }

    private func pixel(_ image: UIImage, _ point: CGPoint) -> (r: UInt8, g: UInt8, b: UInt8)? {
        guard let cg = image.cgImage else {
            return nil
        }
        let k = CGFloat(cg.width) / 140
        var rgba = [UInt8](repeating: 0, count: 4)
        let context = CGContext(
            data: &rgba, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        context?.draw(cg, in: CGRect(
            x: -point.x * k, y: point.y * k - CGFloat(cg.height) + 1, width: CGFloat(cg.width), height: CGFloat(cg.height)))
        return (rgba[0], rgba[1], rgba[2])
    }

    @Test func sceneKitDrawsWhereProjectSaysAndTheNearerSurfaceInFront() throws {
        let scene = ScanLensScene()
        // A red square at 1.5 m in front of a blue wall at 2 m; the lens shows 200 photo px around the centre.
        scene.show([try quad(37.5, -37.5, 112.5, 37.5, z: 1500, u: 0.25), try quad(-2000, -2000, 2000, 2000, z: 2000, u: 0.75)],
                   texture: texture)
        scene.aim(camera, px: 500, py: 400, span: 200, spot: SIMD3(0, 0, 2000))
        let centre = try #require(scene.project(SIMD3(75, 0, 1500), size: 140))
        #expect(abs(centre.x - 105) < 1e-6 && abs(centre.y - 70) < 1e-6)

        let renderer = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
        renderer.scene = scene.scene
        renderer.pointOfView = scene.cameraNode
        let image = renderer.snapshot(atTime: 0, with: CGSize(width: 140, height: 140), antialiasingMode: .none)
        let red = try #require(pixel(image, centre))
        let left = try #require(pixel(image, CGPoint(x: 30, y: 70)))
        let above = try #require(pixel(image, CGPoint(x: 105, y: 40)))
        #expect(red.r > 200 && red.b < 60)
        #expect(left.b > 200 && left.r < 60)
        #expect(above.b > 200 && above.r < 60)
        // The red square's edges are where project() puts them (87.5 to 122.5 across).
        #expect(try #require(pixel(image, CGPoint(x: 90, y: 70))).r > 200)
        #expect(try #require(pixel(image, CGPoint(x: 85, y: 70))).b > 200)
    }
}

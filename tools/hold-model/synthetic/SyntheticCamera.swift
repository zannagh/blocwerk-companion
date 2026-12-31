import Foundation
import simd

/// Takes pictures of the made-up wall from known places.
struct SyntheticCamera: Sendable {
    let pose: simd_float4x4
    let width: Int
    let height: Int
    let focalLength: Float

    static func looking(from place: SIMD3<Float>, at target: SIMD3<Float>, width: Int, height: Int) -> SyntheticCamera {
        let back = simd_normalize(place - target)
        let right = simd_normalize(simd_cross([0, 1, 0], back))
        let up = simd_cross(back, right)
        let pose = simd_float4x4(SIMD4(right, 0), SIMD4(up, 0), SIMD4(back, 0), SIMD4(place, 1))
        return SyntheticCamera(pose: pose, width: width, height: height, focalLength: Float(width) * 0.75)
    }

    /// Colours as BGRA bytes and depth in metres, every `step`th pixel.
    func picture(step: Int = 1) -> (colours: [UInt8], depth: [Float]) {
        let columns = width / step, rows = height / step
        var colours = [UInt8](repeating: 255, count: columns * rows * 4)
        var depth = [Float](repeating: 0, count: columns * rows)
        for row in 0..<rows {
            for column in 0..<columns {
                let (colour, distance) = pixel(Float(column * step) + 0.5, Float(row * step) + 0.5)
                let index = row * columns + column
                depth[index] = distance
                for channel in 0..<3 {
                    colours[index * 4 + channel] = UInt8(simd_clamp(colour[2 - channel], 0, 1) * 255)
                }
            }
        }
        return (colours, depth)
    }

    private func pixel(_ x: Float, _ y: Float) -> (SIMD3<Float>, Float) {
        let ray = SIMD3((x - Float(width) / 2) / focalLength, -(y - Float(height) / 2) / focalLength, -1)
        let turned = pose * SIMD4(ray, 0)
        let direction = simd_normalize(SIMD3(turned.x, turned.y, turned.z))
        let start = SIMD3(pose.columns.3.x, pose.columns.3.y, pose.columns.3.z)
        var travelled: Float = 0
        for _ in 0..<160 {
            let distance = SyntheticWallScene.distance(start + direction * travelled)
            if distance < 0.00005 || travelled > 4 {
                break
            }
            travelled += distance * 0.85
        }
        let hit = start + direction * travelled
        let light = simd_normalize(SIMD3<Float>(0.3, 0.8, 0.9))
        let shade = 0.55 + 0.45 * max(0, simd_dot(SyntheticWallScene.normal(hit), light))
        return (SyntheticWallScene.colour(hit) * shade, travelled / simd_length(ray))
    }
}

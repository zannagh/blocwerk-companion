import ARKit
import simd

/// The picture of the depth sensor as points in the world.
enum DepthCloud {
    static func points(in frame: ARFrame) -> [SIMD3<Float>] {
        guard let map = frame.sceneDepth?.depthMap else {
            return []
        }
        let width = CVPixelBufferGetWidth(map)
        let size = frame.camera.imageResolution
        let lens = CameraIntrinsics(
            matrix: frame.camera.intrinsics, width: Int(size.width), height: Int(size.height))
        return points(depth: values(of: map), width: width, lens: lens, camera: frame.camera.transform)
    }

    /// Every second value of every second row.
    static func points(
        depth: [Float], width: Int, lens: CameraIntrinsics, camera: simd_float4x4
    ) -> [SIMD3<Float>] {
        let scale = Float(lens.width) / Float(width)
        return stride(from: 0, to: depth.count / width, by: 2).flatMap { row in
            stride(from: 0, to: width, by: 2).compactMap { column in
                let distance = depth[row * width + column]
                guard distance > 0, distance.isFinite else {
                    return nil
                }
                let x = ((Float(column) + 0.5) * scale - lens.cx) / lens.fx
                let y = ((Float(row) + 0.5) * scale - lens.cy) / lens.fy
                let world = camera * SIMD4(x * distance, -y * distance, -distance, 1)
                return SIMD3(world.x, world.y, world.z)
            }
        }
    }

    /// Metres, row by row without the filling at the end of a row.
    static func values(of map: CVPixelBuffer) -> [Float] {
        CVPixelBufferLockBaseAddress(map, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(map, .readOnly) }
        guard CVPixelBufferGetPixelFormatType(map) == kCVPixelFormatType_DepthFloat32,
              let base = CVPixelBufferGetBaseAddress(map)
        else {
            return []
        }
        let width = CVPixelBufferGetWidth(map)
        let rowBytes = CVPixelBufferGetBytesPerRow(map)
        return (0..<CVPixelBufferGetHeight(map)).flatMap { row in
            let start = (base + row * rowBytes).assumingMemoryBound(to: Float.self)
            return Array(UnsafeBufferPointer(start: start, count: width))
        }
    }
}

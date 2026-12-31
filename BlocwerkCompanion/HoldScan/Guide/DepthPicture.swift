import CoreVideo
import Foundation

/// One depth map, copied out of the camera's buffer.
struct DepthPicture: Sendable {
    let width: Int
    let height: Int
    let data: Data

    init?(_ map: CVPixelBuffer) {
        let values = DepthCloud.values(of: map)
        guard !values.isEmpty else {
            return nil
        }
        width = CVPixelBufferGetWidth(map)
        height = CVPixelBufferGetHeight(map)
        data = values.withUnsafeBytes { Data($0) }
    }
}

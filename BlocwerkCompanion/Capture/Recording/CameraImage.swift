import CoreVideo

/// Carries the camera pixel buffer to the video encoder.
///
/// `@unchecked Sendable`: ARKit does not write to a captured image after delivering it, and the
/// app only reads it. Few are queued at a time, so ARKit's buffer pool is not exhausted.
struct CameraImage: @unchecked Sendable {
    let pixelBuffer: CVPixelBuffer

    var width: Int { CVPixelBufferGetWidth(pixelBuffer) }
    var height: Int { CVPixelBufferGetHeight(pixelBuffer) }
}

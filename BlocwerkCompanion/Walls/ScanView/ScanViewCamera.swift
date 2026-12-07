import Foundation

/// The camera a panel photo was taken with, fitted to the scan (the server's `ScanViewCamera`): OpenCV axes (x right,
/// y down, z forward), a world point `p` seen at `r * p + t`, focal length and centre in photo pixels, radial `k1`, `k2`.
struct ScanViewCamera: Decodable, Hashable, Sendable {
    let f: Double
    let cx: Double
    let cy: Double
    let k1: Double
    let k2: Double
    /// Row-major 3 x 3.
    let r: [Double]
    let t: [Double]
    let faces: [ScanViewFace]?
}

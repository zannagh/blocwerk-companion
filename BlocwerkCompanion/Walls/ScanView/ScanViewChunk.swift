import simd

/// One piece of the scan mesh and its bounding box, in the wall model's mm.
struct ScanViewChunk: Decodable, Hashable, Sendable {
    let sha: String
    let min: [Double]
    let max: [Double]

    var low: SIMD3<Double> { SIMD3(min[0], min[1], min[2]) }
    var high: SIMD3<Double> { SIMD3(max[0], max[1], max[2]) }
}

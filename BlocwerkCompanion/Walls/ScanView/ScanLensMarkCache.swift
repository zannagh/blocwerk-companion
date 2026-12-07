/// What casting the marks found so far: mesh points by photo pixel, and the points that met none of a set of pieces.
struct ScanLensMarkCache: Sendable {
    var hits: [SIMD2<Double>: SIMD3<Double>] = [:]
    var misses: Set<String> = []
}

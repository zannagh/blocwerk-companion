/// The numbers of one of the two shapes a split hold has.
struct HoldModelNumbers: Codable, Equatable, Sendable {
    /// Metres.
    var size: SIMD3<Float>
    var triangles: Int
    var modelBytes: Int
    /// As `HoldScanResult.closed`.
    var closed: Bool?
}

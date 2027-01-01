/// The numbers of a computed model, to judge it by.
struct HoldScanResult: Codable, Equatable, Sendable {
    /// Pictures handed to the computation.
    var pictures: Int
    /// Pictures the scan has: an iPhone computes with fewer of a large scan. Nil for a loose hold and in older scans.
    var takenPictures: Int?
    /// Pictures the computation could place. Nil where it was not asked (a loose hold).
    var placedPictures: Int?
    /// Size of the model in metres.
    var size: SIMD3<Float>
    var triangles: Int
    var modelBytes: Int
    /// How well the computed camera places fit the phone's own, in metres.
    var poseError: Float?
    /// Scale of the model against the phone's metres, 1 when both agree.
    var scale: Float?
    var cutHeight: Float?
    /// False when wall or a neighbour may still be part of the model.
    var isFree: Bool?
}

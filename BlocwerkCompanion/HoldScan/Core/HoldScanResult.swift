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
    /// How far in front of the depth sensor's plane the pictures found the wall, in metres. Nil up to 2 cm.
    var wallOffset: Float?
    /// False when wall or a neighbour may still be part of the model.
    var isFree: Bool?
    /// True when something that ran out of the box was cut off along a crease.
    var isSplit: Bool?
    /// True when the shown shape is one closed body, with a flat back and added faces where it was open. False when it
    /// could not be closed. Nil for a loose hold and for a model of an older build that was not tried yet.
    var closed: Bool?
    /// Of a split hold the shape that is not shown: with what was cut off, or without it. Nil in older scans.
    var other: HoldModelNumbers?
    /// True when what was cut off was put back. `size`, `triangles` and `modelBytes` are of the shown shape.
    var keepsPart: Bool?

    /// Shows the other shape of a split hold, with its numbers.
    mutating func changeShape() {
        guard let next = other else {
            return
        }
        other = HoldModelNumbers(size: size, triangles: triangles, modelBytes: modelBytes, closed: closed)
        (size, triangles, modelBytes, closed) = (next.size, next.triangles, next.modelBytes, next.closed)
        keepsPart = keepsPart == true ? nil : true
    }
}

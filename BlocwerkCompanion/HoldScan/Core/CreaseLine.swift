import simd

/// The edges where two parts of a model meet.
struct CreaseLine: Sendable {
    /// Bends inward from here on count as a crease, in degrees.
    private static let creaseDegrees: Float = 20
    /// This share of the line has to be a crease: a model has single soft spots in one.
    private static let leastCrease: Float = 0.8

    /// Metres.
    private(set) var length: Float = 0
    /// How far above the wall the line comes, in metres.
    private(set) var highest: Float = 0
    private(set) var middles: [SIMD3<Float>] = []
    private var creased: Float = 0

    init(edges: [SurfaceEdge], between first: Set<Int>, and second: Set<Int>) {
        for edge in edges where first.contains(edge.first) && second.contains(edge.second)
            || second.contains(edge.first) && first.contains(edge.second) {
            length += edge.length
            creased += edge.bend >= Self.creaseDegrees ? edge.length : 0
            highest = max(highest, edge.middle.z)
            middles.append(edge.middle)
        }
    }

    var isCrease: Bool {
        length > 0 && creased >= Self.leastCrease * length
    }
}

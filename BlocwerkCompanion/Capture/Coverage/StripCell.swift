/// One surfel on the strip of the whole wall: along the wall and height, in metres.
struct StripCell: Equatable, Sendable {
    var position: SIMD2<Float>
    var status: CoverageStatus
}

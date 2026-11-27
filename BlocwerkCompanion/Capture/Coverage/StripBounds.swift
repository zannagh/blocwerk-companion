import simd


/// The extent of the strip's cells, in metres.
struct StripBounds {
    var minimum: SIMD2<Float>
    var maximum: SIMD2<Float>

    init?(_ cells: [StripCell]) {
        guard let first = cells.first else {
            return nil
        }
        minimum = cells.reduce(first.position) { simd_min($0, $1.position) }
        maximum = cells.reduce(first.position) { simd_max($0, $1.position) }
    }

    var width: Float { max(maximum.x - minimum.x, 0.5) }
    var height: Float { max(maximum.y - minimum.y, 0.5) }
}

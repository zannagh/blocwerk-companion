/// A measured wall angle in words, as the web's `MeasuredAngleWords` says it. Unlike `WallAngleLabel`, which names a
/// slider position from 0 to 90, a measurement has a sign and may fall outside that range: a negative angle is a slab,
/// a small positive one a slight overhang (never "slab-ish"), and one past a roof is given as its number only.
enum MeasuredAngleText {
    /// Closer to vertical than this, in degrees, is measuring noise.
    static let vertical = 2

    static func text(_ angle: Int) -> String {
        if abs(angle) <= vertical {
            return "Vertical"
        }
        switch angle {
        case ..<0: return "\(-angle)° slab"
        case ..<15: return "\(angle)°, slight overhang"
        case ...WallAngleLabel.range.upperBound: return "\(angle)°, \(WallAngleLabel.text(angle))"
        default: return "\(angle)°"
        }
    }
}

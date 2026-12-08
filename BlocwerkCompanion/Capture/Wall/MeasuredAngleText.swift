/// A measured wall angle in words (`WallAngleLabel`'s, plus a slab, which the settings slider cannot say).
enum MeasuredAngleText {
    /// Closer to vertical than this, in degrees, is measuring noise.
    static let vertical = 2

    static func text(_ angle: Int) -> String {
        if abs(angle) <= vertical {
            return "Vertical"
        }
        return angle < 0 ? "\(-angle)° slab" : "\(angle)°, \(WallAngleLabel.text(angle))"
    }
}

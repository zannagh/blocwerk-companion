/// How the capture exposes: the shutter drives, so motion blur stays small. ISO stays at 800
/// while the shutter moves between the shortest the camera allows and 1/250 s; only when that
/// is still too dark does ISO rise, up to 1600. Metered on the wall, not the whole frame.
enum ExposurePolicy {
    static let iso: Float = 800
    /// The shutter the settings start from and that a normally lit gym gives at ISO 800.
    static let targetDuration: Double = 1.0 / 500
    /// Never slower than this.
    static let longestDuration: Double = 1.0 / 250
    /// ISO rises up to this when the longest shutter is still too dark.
    static let highestISO: Float = 1600
    /// Mean luma of the wall (0…1, full-range Y') the exposure aims at: a mid grey with room for
    /// the bright holds.
    static let targetLuma: Float = 0.42
    /// A wall within this many stops of the target is left alone, so the exposure stays steady.
    static let deadbandStops: Float = 1.0 / 3
    /// Each change goes this share of the way, so one odd frame does not swing it.
    static let stepShare: Float = 0.6
    /// Changes come at most this often, in seconds.
    static let changeInterval: Double = 0.5
    /// The wall is metered this often, in seconds.
    static let meterInterval: Double = 0.2
    /// White balance locks once the session has run this long, in seconds.
    static let whiteBalanceSettle: Double = 1
}

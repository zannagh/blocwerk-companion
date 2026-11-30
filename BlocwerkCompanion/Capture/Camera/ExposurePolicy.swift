/// How the capture exposes: the shutter holds 1/500 s, short enough for handheld motion, and ISO
/// follows the light between the format's lowest and 800 (less light amplified is less noise and
/// less noise reduction smearing the holds). Only at the lowest ISO does the shutter get shorter;
/// when ISO 800 is too dark the shutter lengthens up to 1/250 s, then ISO rises up to 1600.
/// Metered on the wall, not the whole frame.
enum ExposurePolicy {
    /// The highest ISO at the target shutter; the settings start here.
    static let iso: Float = 800
    /// The shutter held while ISO can follow the light.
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
    /// The wall has to stay too dark at the slowest setting this long, in seconds, before the
    /// low-light note may show.
    static let lowLightAfter: Double = 2
    /// The low-light note may show this long into recording, in seconds: the exposure needs a
    /// few seconds to reach its slowest setting after the screen opens.
    static let lowLightWindow: Double = 30
    /// White balance locks once the session has run this long, in seconds.
    static let whiteBalanceSettle: Double = 1
}

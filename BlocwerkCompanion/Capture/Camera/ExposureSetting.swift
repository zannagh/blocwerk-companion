/// A shutter time and ISO.
struct ExposureSetting: Equatable, Sendable {
    /// Seconds.
    var duration: Double
    var iso: Float

    /// Light gathered, in ISO-seconds; equal values give the same brightness.
    var exposure: Double {
        duration * Double(iso)
    }
}

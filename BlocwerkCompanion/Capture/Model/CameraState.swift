/// The capture device's settings when a frame arrived; shows whether the lock held.
struct CameraState: Codable, Equatable, Sendable {
    /// 0 (near) to 1 (far).
    var lensPosition: Float
    var iso: Float
    /// Seconds.
    var exposureDuration: Double
    /// Red, green, blue.
    var whiteBalanceGains: [Float]
}

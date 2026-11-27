/// What could be locked on the camera when recording started, and the values at that moment.
struct CameraLockInfo: Codable, Equatable, Sendable {
    var exposureLocked: Bool
    var whiteBalanceLocked: Bool
    var focusLocked: Bool
    /// Seconds.
    var exposureDuration: Double
    var iso: Float
    /// 0 (near) to 1 (far).
    var lensPosition: Float
    /// Red, green, blue.
    var whiteBalanceGains: [Float]

    var isFullyLocked: Bool {
        exposureLocked && whiteBalanceLocked && focusLocked
    }
}

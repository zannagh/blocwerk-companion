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
    /// The shutter and ISO are set by the app (`ExposurePolicy`) and move with the wall's
    /// brightness, rather than locked or left to the camera.
    var exposureManual: Bool?

    var isFullyLocked: Bool {
        exposureLocked && whiteBalanceLocked && focusLocked
    }
}

import Foundation

/// The camera settings locked when recording started.
struct ExposureLock: Codable, Equatable, Sendable {
    var exposureDurationSeconds: Double
    var iso: Float
    var whiteBalanceRed: Float
    var whiteBalanceGreen: Float
    var whiteBalanceBlue: Float
    /// 0 (near) to 1 (far).
    var lensPosition: Float
    /// Session time of the lock.
    var lockedAt: TimeInterval
    /// Whether each setting could be locked; written per segment, left out at the top level.
    var exposureLocked: Bool?
    var whiteBalanceLocked: Bool?
    var focusLocked: Bool?

    init(_ lock: CameraLockInfo, at time: TimeInterval, withFlags: Bool = false) {
        exposureDurationSeconds = lock.exposureDuration
        iso = lock.iso
        let gains = lock.whiteBalanceGains + [1, 1, 1]
        whiteBalanceRed = gains[0]
        whiteBalanceGreen = gains[1]
        whiteBalanceBlue = gains[2]
        lensPosition = lock.lensPosition
        lockedAt = time
        if withFlags {
            exposureLocked = lock.exposureLocked
            whiteBalanceLocked = lock.whiteBalanceLocked
            focusLocked = lock.focusLocked
        }
    }
}

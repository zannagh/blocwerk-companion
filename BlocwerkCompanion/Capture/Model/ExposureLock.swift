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
    /// Whether each setting could be locked, at the top level and per segment.
    var exposureLocked: Bool?
    var whiteBalanceLocked: Bool?
    var focusLocked: Bool?
    /// The shutter and ISO were set by the app and followed the wall (`CaptureSettings.exposure`).
    var exposureManual: Bool?

    init(_ lock: CameraLockInfo, at time: TimeInterval, withFlags: Bool = false) {
        // Clamped: one value outside the server's ranges would reject the package.
        // A value that is not a number takes a neutral one; the flags still say what was locked.
        let exposure = lock.exposureDuration > 0 ? lock.exposureDuration : 1.0 / 60
        exposureDurationSeconds = ServerRanges.clamp(exposure, to: ServerRanges.exposureSeconds) ?? 1.0 / 60
        iso = ServerRanges.clamp(lock.iso > 0 ? lock.iso : 100, to: ServerRanges.iso) ?? 100
        let gains = (lock.whiteBalanceGains + [1, 1, 1]).map { ServerRanges.clamp($0, to: ServerRanges.whiteBalanceGain) ?? 1 }
        whiteBalanceRed = gains[0]
        whiteBalanceGreen = gains[1]
        whiteBalanceBlue = gains[2]
        lensPosition = ServerRanges.clamp(lock.lensPosition, to: ServerRanges.lensPosition) ?? 0.5
        lockedAt = time
        if withFlags {
            exposureLocked = lock.exposureLocked
            whiteBalanceLocked = lock.whiteBalanceLocked
            focusLocked = lock.focusLocked
            exposureManual = lock.exposureManual
        }
    }
}

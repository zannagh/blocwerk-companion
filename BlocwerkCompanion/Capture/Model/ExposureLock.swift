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
        // Clamped: one value outside the server's ranges would reject the package.
        exposureDurationSeconds = ServerRanges.clamp(lock.exposureDuration, to: ServerRanges.exposureSeconds)
        iso = lock.iso.isFinite ? max(lock.iso, ServerRanges.minimumISO) : ServerRanges.minimumISO
        let gains = (lock.whiteBalanceGains + [1, 1, 1]).map { ServerRanges.clamp($0, to: ServerRanges.whiteBalanceGain) }
        whiteBalanceRed = gains[0]
        whiteBalanceGreen = gains[1]
        whiteBalanceBlue = gains[2]
        lensPosition = ServerRanges.clamp(lock.lensPosition, to: ServerRanges.lensPosition)
        lockedAt = time
        if withFlags {
            exposureLocked = lock.exposureLocked
            whiteBalanceLocked = lock.whiteBalanceLocked
            focusLocked = lock.focusLocked
        }
    }
}

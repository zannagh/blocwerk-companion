import Foundation

/// The value ranges the server accepts (docs/scan-package.md). One value outside them rejects
/// the whole package, so values are clamped or left out before they are written.
enum ServerRanges {
    static let exposureSeconds: ClosedRange<Double> = 0...1
    static let whiteBalanceGain: ClosedRange<Float> = 1...16
    static let lensPosition: ClosedRange<Float> = 0...1
    /// ISO must be above zero.
    static let minimumISO: Float = 1

    static func clamp<T: Comparable & FloatingPoint>(_ value: T, to range: ClosedRange<T>) -> T {
        guard value.isFinite else {
            return range.lowerBound
        }
        return Swift.min(Swift.max(value, range.lowerBound), range.upperBound)
    }
}

extension CameraState {
    /// Clamped into the server's ranges; nil when a value is unusable (no ISO, missing gains).
    var sanitized: CameraState? {
        guard iso.isFinite, iso > 0, whiteBalanceGains.count == 3, exposureDurationSeconds.isFinite else {
            return nil
        }
        return CameraState(
            lensPosition: ServerRanges.clamp(lensPosition, to: ServerRanges.lensPosition),
            iso: iso,
            exposureDurationSeconds: ServerRanges.clamp(exposureDurationSeconds, to: ServerRanges.exposureSeconds),
            whiteBalanceGains: whiteBalanceGains.map { ServerRanges.clamp($0, to: ServerRanges.whiteBalanceGain) })
    }
}

extension CameraLockInfo {
    /// When the camera could not be configured, the server still needs an exposure lock: the
    /// first frame's settings (or neutral ones), marked as not locked.
    static func unlocked(from state: CameraState?) -> CameraLockInfo {
        let state = state?.sanitized
        return CameraLockInfo(
            exposureLocked: false, whiteBalanceLocked: false, focusLocked: false,
            exposureDuration: state?.exposureDurationSeconds ?? 1.0 / 60, iso: state?.iso ?? 100,
            lensPosition: state?.lensPosition ?? 0.5, whiteBalanceGains: state?.whiteBalanceGains ?? [1, 1, 1])
    }
}

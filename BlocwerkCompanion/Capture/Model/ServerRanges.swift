import Foundation

/// The value ranges the server accepts (ScanManifestValidator.Camera in the Blocwerk repository:
/// exposure strictly between 0 and 1 s, ISO strictly between 0 and 100 000, gains 1 to 16, lens
/// position 0 to 1). One value outside them rejects the whole package, so values are clamped
/// into them or left out before they are written.
enum ServerRanges {
    /// Inside the server's open interval (0, 1).
    static let exposureSeconds: ClosedRange<Double> = 0.000_001...0.999
    /// Inside the server's open interval (0, 100 000).
    static let iso: ClosedRange<Float> = 1...99_999
    static let whiteBalanceGain: ClosedRange<Float> = 1...16
    static let lensPosition: ClosedRange<Float> = 0...1

    /// Nil for a value that is not a number.
    static func clamp<T: Comparable & FloatingPoint>(_ value: T, to range: ClosedRange<T>) -> T? {
        guard value.isFinite else {
            return nil
        }
        return Swift.min(Swift.max(value, range.lowerBound), range.upperBound)
    }
}

extension CameraState {
    /// Clamped into the server's ranges; nil when a value is unusable (not a number, no
    /// exposure, no ISO, missing gains), and then the frame is written without it.
    var sanitized: CameraState? {
        guard iso > 0, exposureDurationSeconds > 0, whiteBalanceGains.count == 3,
              let lens = ServerRanges.clamp(lensPosition, to: ServerRanges.lensPosition),
              let iso = ServerRanges.clamp(iso, to: ServerRanges.iso),
              let exposure = ServerRanges.clamp(exposureDurationSeconds, to: ServerRanges.exposureSeconds)
        else {
            return nil
        }
        let gains = whiteBalanceGains.compactMap { ServerRanges.clamp($0, to: ServerRanges.whiteBalanceGain) }
        guard gains.count == 3 else {
            return nil
        }
        return CameraState(lensPosition: lens, iso: iso, exposureDurationSeconds: exposure, whiteBalanceGains: gains)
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

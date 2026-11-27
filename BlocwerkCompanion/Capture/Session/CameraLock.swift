import ARKit
import AVFoundation

/// Freezes exposure (with ISO), white balance and focus on the camera ARKit records from, so the
/// whole video looks the same. Unlocking returns to continuous automatic control.
@MainActor
struct CameraLock {
    private var device: AVCaptureDevice? {
        ARWorldTrackingConfiguration.configurableCaptureDeviceForPrimaryCamera
    }

    /// Nil when the camera cannot be configured at all.
    func lock() -> CameraLockInfo? {
        guard let device, (try? device.lockForConfiguration()) != nil else {
            return nil
        }
        defer { device.unlockForConfiguration() }
        let exposure = device.isExposureModeSupported(.locked)
        if exposure {
            device.exposureMode = .locked
        }
        let whiteBalance = device.isWhiteBalanceModeSupported(.locked)
        if whiteBalance {
            device.whiteBalanceMode = .locked
        }
        let focus = device.isFocusModeSupported(.locked)
        if focus {
            device.focusMode = .locked
        }
        let gains = device.deviceWhiteBalanceGains
        return CameraLockInfo(
            exposureLocked: exposure, whiteBalanceLocked: whiteBalance, focusLocked: focus,
            exposureDuration: device.exposureDuration.seconds, iso: device.iso,
            lensPosition: device.lensPosition,
            whiteBalanceGains: [gains.redGain, gains.greenGain, gains.blueGain])
    }

    func unlock() {
        guard let device, (try? device.lockForConfiguration()) != nil else {
            return
        }
        defer { device.unlockForConfiguration() }
        if device.isExposureModeSupported(.continuousAutoExposure) {
            device.exposureMode = .continuousAutoExposure
        }
        if device.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
            device.whiteBalanceMode = .continuousAutoWhiteBalance
        }
        if device.isFocusModeSupported(.continuousAutoFocus) {
            device.focusMode = .continuousAutoFocus
        }
    }
}

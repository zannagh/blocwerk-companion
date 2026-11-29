import ARKit
import AVFoundation

/// Sets up the camera ARKit records from (`ExposurePolicy`): continuous autofocus, a shutter and
/// ISO set by hand and moved by the wall's brightness, and white balance locked once it settled.
/// Every change goes to the event log; each frame records the camera's values anyway.
///
/// `@unchecked Sendable`: all state is touched on `queue` only.
final class CameraControl: @unchecked Sendable {
    private let queue = DispatchQueue(label: "me.zannagh.blocwerk.ios.camera", qos: .userInitiated)
    private var controller = ExposureController(limits: .wide)
    private var current: ExposureSetting?
    private var sessionStart = ProcessInfo.processInfo.systemUptime
    private var whiteBalanceLocked = false
    private var log: @Sendable (String, [String: Double]) -> Void = { _, _ in }

    private var device: AVCaptureDevice? {
        ARWorldTrackingConfiguration.configurableCaptureDeviceForPrimaryCamera
    }

    /// Where changes are logged; called on the camera's queue.
    func setLog(_ log: @escaping @Sendable (String, [String: Double]) -> Void) {
        queue.async { self.log = log }
    }

    /// After every session run: ARKit may have reset the device. White balance stays automatic
    /// until recording locks it, unless it is locked already.
    /// - Returns: whether the exposure could be set by hand.
    @discardableResult
    func prepare(newSession: Bool) -> Bool {
        queue.sync {
            if newSession {
                sessionStart = ProcessInfo.processInfo.systemUptime
                whiteBalanceLocked = false
            }
            return configure()
        }
    }

    /// At the start of each segment: locks white balance (once it had a second to settle) and
    /// says what the segment records with.
    func prepareRecording() -> CameraLockInfo? {
        queue.sync {
            let manual = configure()
            let settle = ExposurePolicy.whiteBalanceSettle - (ProcessInfo.processInfo.systemUptime - sessionStart)
            if settle > 0 {
                queue.asyncAfter(deadline: .now() + settle) { [self] in lockWhiteBalance() }
            } else {
                lockWhiteBalance()
            }
            return info(manualExposure: manual)
        }
    }

    /// After a recording: white balance follows the light again. The exposure stays manual and
    /// keeps following the wall, so the next recording starts from a settled one.
    func release() {
        queue.sync {
            whiteBalanceLocked = false
            guard let device, (try? device.lockForConfiguration()) != nil else {
                return
            }
            defer { device.unlockForConfiguration() }
            if device.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
                device.whiteBalanceMode = .continuousAutoWhiteBalance
            }
        }
    }

    /// The wall's brightness from the latest frame.
    func meter(luma: Float, at time: TimeInterval) {
        queue.async { [self] in
            guard let setting = current, let next = controller.next(luma: luma, current: setting, at: time) else {
                return
            }
            if apply(next) {
                log("exposure", ["duration": next.duration, "iso": Double(next.iso), "wallLuma": Double(luma), "t": time])
            }
        }
    }
}

extension CameraControl {
    /// Continuous autofocus and the current (or first) shutter and ISO.
    private func configure() -> Bool {
        guard let device else {
            return false
        }
        controller.limits = Self.limits(of: device)
        log("cameraFormat", [
            "shortestDuration": controller.limits.shortestDuration, "longestDuration": controller.limits.longestDuration,
            "lowestISO": Double(controller.limits.lowestISO), "highestISO": Double(controller.limits.highestISO),
        ])
        if (try? device.lockForConfiguration()) != nil {
            if device.isFocusModeSupported(.continuousAutoFocus) {
                device.focusMode = .continuousAutoFocus
            }
            device.unlockForConfiguration()
        }
        let setting = current ?? controller.initial
        guard apply(setting) else {
            return false
        }
        log("exposure", ["duration": setting.duration, "iso": Double(setting.iso), "start": 1])
        return true
    }

    /// Sets the shutter and ISO, kept within what the active format allows (outside it AVFoundation
    /// raises an exception).
    private func apply(_ wanted: ExposureSetting) -> Bool {
        guard let device, device.isExposureModeSupported(.custom), (try? device.lockForConfiguration()) != nil else {
            return false
        }
        defer { device.unlockForConfiguration() }
        controller.limits = Self.limits(of: device)
        let setting = controller.limits.clamped(wanted)
        device.setExposureModeCustom(
            duration: CMTime(seconds: setting.duration, preferredTimescale: 1_000_000), iso: setting.iso)
        current = setting
        return true
    }

    private func lockWhiteBalance() {
        guard !whiteBalanceLocked, let device, device.isWhiteBalanceModeSupported(.locked),
              (try? device.lockForConfiguration()) != nil
        else {
            return
        }
        device.whiteBalanceMode = .locked
        device.unlockForConfiguration()
        whiteBalanceLocked = true
        let gains = device.deviceWhiteBalanceGains
        log("whiteBalanceLocked", ["red": Double(gains.redGain), "green": Double(gains.greenGain), "blue": Double(gains.blueGain)])
    }

    private func info(manualExposure: Bool) -> CameraLockInfo? {
        guard let device else {
            return nil
        }
        let gains = device.deviceWhiteBalanceGains
        // Exposure and focus move on purpose now; the flags say so.
        return CameraLockInfo(
            exposureLocked: false, whiteBalanceLocked: device.isWhiteBalanceModeSupported(.locked), focusLocked: false,
            exposureDuration: current?.duration ?? device.exposureDuration.seconds, iso: current?.iso ?? device.iso,
            lensPosition: device.lensPosition, whiteBalanceGains: [gains.redGain, gains.greenGain, gains.blueGain],
            exposureManual: manualExposure)
    }

    private static func limits(of device: AVCaptureDevice) -> ExposureLimits {
        let format = device.activeFormat
        return ExposureLimits(
            shortestDuration: format.minExposureDuration.seconds, longestDuration: format.maxExposureDuration.seconds,
            lowestISO: format.minISO, highestISO: format.maxISO)
    }
}

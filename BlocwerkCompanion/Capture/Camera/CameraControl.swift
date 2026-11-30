import ARKit
import AVFoundation
import Synchronization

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
    /// Rises with every new session and every release, so a deferred white-balance lock of an
    /// earlier recording does nothing.
    private var generation = 0
    private var log: @Sendable (String, [String: Double]) -> Void = { _, _ in }
    /// Since when the wall has been too dark at the longest shutter and the highest ISO.
    private var lowLightSince: TimeInterval?
    private let lowLight = Mutex(false)

    /// The light has been too low for the capture's slowest setting for a couple of seconds.
    var isLightLow: Bool {
        lowLight.withLock { $0 }
    }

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
                generation += 1
                unlockWhiteBalance()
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
                let scheduled = generation
                queue.asyncAfter(deadline: .now() + settle) { [self] in
                    if generation == scheduled {
                        lockWhiteBalance()
                    }
                }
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
            generation += 1
            unlockWhiteBalance()
        }
    }

    /// Logs the format's limits and the current exposure, for a package that opened its event
    /// log after the camera was set up.
    func logState() {
        queue.async { [self] in
            logLimits()
            if let current {
                log("exposure", ["duration": current.duration, "iso": Double(current.iso), "start": 1])
            }
        }
    }

    /// The wall's brightness from the latest frame.
    func meter(luma: Float, at time: TimeInterval) {
        queue.async { [self] in
            guard let setting = current else {
                return
            }
            noteLight(luma: luma, setting: setting, at: time)
            // ARKit may reconfigure the device after a run; the exposure is set again then.
            if let device, device.exposureMode != .custom, apply(setting) {
                log("exposureReapplied", ["duration": setting.duration, "iso": Double(setting.iso)])
            }
            guard let next = controller.next(luma: luma, current: setting, at: time) else {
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
        logLimits()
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
        // Clamped again as a CMTime: rounding to microseconds may fall just outside the format's
        // range, and AVFoundation raises an exception there.
        let format = device.activeFormat
        let duration = CMTimeClampToRange(
            CMTime(seconds: setting.duration, preferredTimescale: 1_000_000),
            range: CMTimeRange(start: format.minExposureDuration, end: format.maxExposureDuration))
        device.setExposureModeCustom(duration: duration, iso: min(max(setting.iso, format.minISO), format.maxISO))
        current = setting
        return true
    }

    private func noteLight(luma: Float, setting: ExposureSetting, at time: TimeInterval) {
        lowLightSince = controller.isLightLow(luma: luma, current: setting) ? lowLightSince ?? time : nil
        let low = lowLightSince.map { time - $0 >= ExposurePolicy.lowLightAfter } ?? false
        lowLight.withLock { $0 = low }
    }

    private func logLimits() {
        log("cameraFormat", [
            "shortestDuration": controller.limits.shortestDuration, "longestDuration": controller.limits.longestDuration,
            "lowestISO": Double(controller.limits.lowestISO), "highestISO": Double(controller.limits.highestISO),
        ])
    }

    private func unlockWhiteBalance() {
        whiteBalanceLocked = false
        guard let device, device.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance),
              (try? device.lockForConfiguration()) != nil
        else {
            return
        }
        device.whiteBalanceMode = .continuousAutoWhiteBalance
        device.unlockForConfiguration()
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
            exposureLocked: false, whiteBalanceLocked: whiteBalanceLocked, focusLocked: false,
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

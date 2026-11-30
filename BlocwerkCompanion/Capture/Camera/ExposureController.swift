import Foundation

/// Decides the next shutter and ISO from how bright the wall is (`ExposurePolicy`). Pure: the
/// phone feeds it the metered wall, the tests numbers.
struct ExposureController: Sendable {
    var limits: ExposureLimits
    private var lastChange: TimeInterval?

    init(limits: ExposureLimits) {
        self.limits = limits
    }

    /// The setting to start from: ISO 800 at 1/500 s, within what the format allows.
    var initial: ExposureSetting {
        limits.clamped(ExposureSetting(duration: ExposurePolicy.targetDuration, iso: ExposurePolicy.iso))
    }

    /// The new setting, or nil to keep the current one.
    /// - Parameter luma: the wall's mean luma, 0…1.
    mutating func next(luma: Float, current: ExposureSetting, at time: TimeInterval) -> ExposureSetting? {
        guard luma > 0.002 else {
            return nil
        }
        if let lastChange, time - lastChange < ExposurePolicy.changeInterval, time >= lastChange {
            return nil
        }
        let error = log2(ExposurePolicy.targetLuma / luma)
        guard abs(error) >= ExposurePolicy.deadbandStops else {
            return nil
        }
        let wanted = current.exposure * Double(exp2(error * ExposurePolicy.stepShare))
        let setting = split(wanted)
        guard setting != current else {
            return nil
        }
        lastChange = time
        return setting
    }

    /// Around a normally lit wall the shutter stays at 1/500 s and ISO moves (down to the format's
    /// lowest, up to 800): enough light buys less noise, not a shorter shutter. Only at the lowest
    /// ISO does the shutter get shorter. When ISO 800 is not enough the shutter lengthens up to
    /// 1/250 s, and only then ISO rises up to 1600.
    func split(_ exposure: Double) -> ExposureSetting {
        limits.clamped(unclampedSplit(exposure))
    }

    private func unclampedSplit(_ exposure: Double) -> ExposureSetting {
        let base = min(max(ExposurePolicy.iso, limits.lowestISO), limits.highestISO)
        let longest = min(ExposurePolicy.longestDuration, limits.longestDuration)
        let target = min(max(ExposurePolicy.targetDuration, limits.shortestDuration), longest)
        let isoAtTarget = Float(exposure / target)
        if isoAtTarget < limits.lowestISO {
            let duration = max(exposure / Double(limits.lowestISO), limits.shortestDuration)
            return ExposureSetting(duration: duration, iso: limits.lowestISO)
        }
        if isoAtTarget <= base {
            return ExposureSetting(duration: target, iso: isoAtTarget)
        }
        let duration = exposure / Double(base)
        if duration <= longest {
            return ExposureSetting(duration: duration, iso: base)
        }
        let highest = min(ExposurePolicy.highestISO, limits.highestISO)
        return ExposureSetting(duration: longest, iso: min(Float(exposure / longest), highest))
    }

    /// The wall is still too dark with the longest shutter and the highest ISO the capture allows:
    /// the light itself is low, not the setting.
    func isLightLow(luma: Float, current: ExposureSetting) -> Bool {
        let longest = min(ExposurePolicy.longestDuration, limits.longestDuration)
        let highest = min(ExposurePolicy.highestISO, limits.highestISO)
        guard current.duration >= longest * 0.99, current.iso >= highest * 0.99, luma > 0.002 else {
            return false
        }
        return log2(ExposurePolicy.targetLuma / luma) >= ExposurePolicy.deadbandStops
    }
}

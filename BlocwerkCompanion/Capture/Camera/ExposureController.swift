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

    /// Shutter first at ISO 800, up to 1/250 s; past that ISO up to 1600; in very bright light the
    /// shortest shutter with a lower ISO.
    func split(_ exposure: Double) -> ExposureSetting {
        let iso = min(max(ExposurePolicy.iso, limits.lowestISO), limits.highestISO)
        let longest = min(ExposurePolicy.longestDuration, limits.longestDuration)
        var duration = exposure / Double(iso)
        if duration > longest {
            let raised = Float(exposure / longest)
            let highest = min(ExposurePolicy.highestISO, limits.highestISO)
            return ExposureSetting(duration: longest, iso: min(max(raised, iso), highest))
        }
        if duration < limits.shortestDuration {
            duration = limits.shortestDuration
            let lowered = Float(exposure / duration)
            return ExposureSetting(duration: duration, iso: max(min(lowered, iso), limits.lowestISO))
        }
        return ExposureSetting(duration: duration, iso: iso)
    }
}

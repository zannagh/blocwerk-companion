import Testing
@testable import Blocwerk

struct DepthSamplerTests {
    /// How many of the 30 fps frames in one second get depth.
    private func samples(intervalScale: Double) -> [Int] {
        var sampler = DepthSampler()
        return (0..<30).filter { frame in
            let time = 100 + Double(frame) / 30
            guard sampler.isDue(at: time, intervalScale: intervalScale) else {
                return false
            }
            sampler.markSampled(at: time)
            return true
        }
    }

    @Test func samplesDepthAtFivePerSecondFromTheFirstFrame() {
        #expect(samples(intervalScale: 1) == [0, 6, 12, 18, 24])
    }

    @Test func thermalPressureSamplesLessOften() {
        #expect(samples(intervalScale: ThermalPolicy.throttled.intervalScale) == [0, 18])
    }

    @Test func askingDoesNotUseUpTheSample() {
        let sampler = DepthSampler()
        _ = sampler.isDue(at: 0)

        #expect(sampler.isDue(at: 0))
    }

    @Test func thermalPolicyFollowsTheDeviceState() {
        #expect(ThermalPolicy(.nominal) == .normal)
        #expect(ThermalPolicy(.fair) == .normal)
        #expect(ThermalPolicy(.serious) == .throttled)
        #expect(ThermalPolicy(.critical) == .stop)
    }
}

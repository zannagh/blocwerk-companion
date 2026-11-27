import Testing
@testable import Blocwerk

struct DepthSamplerTests {
    /// Which of the 30 fps frames in one second get depth.
    private func samples(written: (Int) -> Bool = { _ in true }) -> [Int] {
        var sampler = DepthSampler()
        return (0..<30).filter { frame in
            let time = 100 + Double(frame) / 30
            guard sampler.isDue(at: time) else {
                return false
            }
            sampler.markQueued()
            sampler.markHandled(at: time, written: written(frame))
            return true
        }
    }

    @Test func samplesDepthAtFivePerSecondFromTheFirstFrame() {
        #expect(samples() == [0, 6, 12, 18, 24])
    }

    @Test func depthThatWasNotWrittenIsSampledAgainOnTheNextFrame() {
        #expect(samples(written: { $0 != 6 }) == [0, 6, 7, 13, 19, 25])
    }

    @Test func asksForNoSecondSampleWhileOneIsQueued() {
        var sampler = DepthSampler()
        sampler.markQueued()

        #expect(!sampler.isDue(at: 10))
    }

    @Test func askingDoesNotUseUpTheSample() {
        let sampler = DepthSampler()
        _ = sampler.isDue(at: 0)

        #expect(sampler.isDue(at: 0))
    }

    @Test func thermalPolicyStopsFromSeriousOn() {
        #expect(ThermalPolicy(.nominal) == .normal)
        #expect(ThermalPolicy(.fair) == .normal)
        #expect(ThermalPolicy(.serious) == .stop)
        #expect(ThermalPolicy(.critical) == .stop)
    }
}

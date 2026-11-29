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

    @Test func samplesDepthAtTenPerSecondFromTheFirstFrame() {
        #expect(samples() == [0, 3, 6, 9, 12, 15, 18, 21, 24, 27])
    }

    @Test func depthThatWasNotWrittenIsSampledAgainOnTheNextFrame() {
        #expect(samples(written: { $0 != 6 }) == [0, 3, 6, 7, 10, 13, 16, 19, 22, 25, 28])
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
        #expect(ThermalPolicy(.serious) == .hot)
        #expect(ThermalPolicy(.critical) == .stop)
    }
}

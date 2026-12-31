import Foundation

/// Measures one step after the other.
struct StepClock {
    let progress: @Sendable (HoldStepTime.Step, Double) -> Void
    private var times: [HoldStepTime] = []
    private var running: (step: HoldStepTime.Step, since: ContinuousClock.Instant)?

    init(progress: @escaping @Sendable (HoldStepTime.Step, Double) -> Void) {
        self.progress = progress
    }

    mutating func start(_ step: HoldStepTime.Step) {
        stop()
        running = (step, .now)
        progress(step, 0)
    }

    mutating func finish() -> [HoldStepTime] {
        stop()
        return times
    }

    private mutating func stop() {
        if let running {
            times.set(running.step, seconds: (ContinuousClock.now - running.since) / .seconds(1))
        }
        running = nil
    }
}

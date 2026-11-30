import Foundation
import Testing
@testable import Blocwerk

/// The four stages: each advances when its goal is met, or on a skip.
struct StageTrackerTests {
    private func summary(total: Float = 10, sharp: Float = 0, green: Float = 0) -> CoverageSummary {
        var summary = CoverageSummary()
        summary.area[.green] = green
        summary.area[.red] = total - green
        summary.mainArea = total
        summary.mainSharpArea = sharp
        summary.mainGreenArea = green
        summary.sharpArea = sharp
        return summary
    }

    private func input(
        _ time: TimeInterval, distance: Float?, at position: SIMD3<Float> = .zero,
        summary: CoverageSummary? = nil, special: Float = 5
    ) -> StageInput {
        StageInput(
            timestamp: time, cameraPosition: position, distance: distance,
            summary: summary ?? self.summary(), specialWeakArea: special)
    }

    /// Feeds frames five times a second from `from` to `to` seconds.
    private func run(
        _ tracker: inout StageTracker, from: Double, to: Double, distance: Float,
        at position: SIMD3<Float> = .zero, summary: CoverageSummary? = nil, special: Float = 5
    ) {
        for step in Int(from * 5)..<Int(to * 5) {
            tracker.update(input(Double(step) / 5, distance: distance, at: position, summary: summary, special: special))
        }
    }

    @Test func theFarPassNeedsAMinuteOfFarFilmingOnceTheWallStopsGrowing() {
        var tracker = StageTracker()
        run(&tracker, from: 0, to: 50, distance: 1.2)
        // Close filming does not count towards the far pass.
        #expect(tracker.stage == .farPass)
        #expect(tracker.status.progress == 0)
        run(&tracker, from: 50, to: 112, distance: 2.7)
        #expect(tracker.stage == .closeStrips)
    }

    @Test func aGrowingWallKeepsTheFarPassGoingUntilTwoMinutes() {
        var tracker = StageTracker()
        for step in 0..<(119 * 5) {
            let time = Double(step) / 5
            tracker.update(input(time, distance: 2.6, summary: summary(total: 5 + Float(time))))
        }
        #expect(tracker.stage == .farPass)
        #expect(tracker.status.isMapping)
        run(&tracker, from: 119, to: 122, distance: 2.6, summary: summary(total: 200))
        #expect(tracker.stage == .closeStrips)
    }

    @Test func stripsGoStraightThenFromTheSideThenOn() {
        var tracker = StageTracker()
        tracker.skip()
        run(&tracker, from: 0, to: 1, distance: 1, summary: summary(sharp: 5))
        #expect(!tracker.status.stripsFromTheSide)
        #expect(abs(tracker.status.progress - Float(5) / 10 / StageGoals.sharpShare / 2) < 1e-3)
        run(&tracker, from: 1, to: 2, distance: 1, summary: summary(sharp: 8))
        #expect(tracker.status.stripsFromTheSide)
        #expect(tracker.stage == .closeStrips)
        run(&tracker, from: 2, to: 3, distance: 1, summary: summary(sharp: 8, green: 8))
        #expect(tracker.stage == .specialAreas)
    }

    @Test func specialAreasEndWhenLittleWeakAreaIsLeft() {
        var tracker = StageTracker()
        tracker.skip()
        tracker.skip()
        run(&tracker, from: 0, to: 1, distance: 1, special: 2)
        #expect(tracker.stage == .specialAreas)
        #expect(tracker.status.progress == 0)
        run(&tracker, from: 1, to: 2, distance: 1, special: 1)
        #expect(abs(tracker.status.progress - 0.5) < 1e-3)
        run(&tracker, from: 2, to: 3, distance: 1, special: 0.1)
        #expect(tracker.stage == .closingPass)
    }

    @Test func theClosingPassEndsFarAwayWhereTheScanStarted() {
        var tracker = StageTracker()
        tracker.update(input(0, distance: 2.5, at: [0, 0, 0]))
        tracker.skip()
        tracker.skip()
        tracker.skip()
        #expect(tracker.stage == .closingPass)
        // Far long enough, but at the other end of the wall.
        run(&tracker, from: 1, to: 30, distance: 2.6, at: [4, 0, 0])
        #expect(!tracker.status.isComplete)
        #expect(tracker.status.progress < 1)
        run(&tracker, from: 30, to: 31, distance: 2.6, at: [0.5, 0.3, 0.4])
        #expect(tracker.status.isComplete)
        #expect(tracker.status.progress == 1)
    }

    @Test func aPauseDoesNotCountAsFilming() {
        var tracker = StageTracker()
        tracker.update(input(0, distance: 2.6))
        tracker.pause()
        tracker.update(input(100, distance: 2.6))
        #expect(tracker.status.progress == 0)
    }

    @Test func skippingThePastTheLastStageCompletesTheScan() {
        var tracker = StageTracker()
        for _ in ScanStage.allCases {
            #expect(tracker.status.canSkip)
            tracker.skip()
        }
        #expect(tracker.status.isComplete)
        #expect(!tracker.status.canSkip)
        #expect(tracker.stage == .closingPass)
    }
}

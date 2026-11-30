import Foundation
import Testing
import simd
@testable import Blocwerk

struct StallWatchTests {
    private func summary(red: Float, green: Float = 0) -> CoverageSummary {
        var summary = CoverageSummary()
        summary.area[.red] = red
        summary.area[.green] = green
        return summary
    }

    @Test func stallsAfterFiveSecondsWithoutNewData() {
        var watch = StallWatch()
        var stalled: [Bool] = []
        for (red, green, time) in [(Float(5), Float(0), 0.0), (5, 0, 4.9), (5, 0, 5), (4, 1, 6), (4, 1, 10.9), (4, 1, 11)] {
            stalled.append(watch.note(summary(red: red, green: green), at: time))
        }
        // Something turned green at 6 s: progress again.
        #expect(stalled == [false, false, true, false, false, true])
    }

    @Test func jitterIsNotNewData() {
        var watch = StallWatch()
        _ = watch.note(summary(red: 5), at: 0)
        var stalled = false
        for step in 1...30 {
            stalled = watch.note(summary(red: 5 + (step.isMultiple(of: 2) ? 0.01 : 0)), at: Double(step) * 0.2)
        }
        #expect(stalled)
    }

    @Test func restartsAfterAPause() {
        var watch = StallWatch()
        _ = watch.note(summary(red: 5), at: 0)
        watch.restart()
        let stalled = watch.note(summary(red: 5), at: 20)
        #expect(!stalled)
    }
}

struct StallCoachTests {
    private func target(at centre: SIMD3<Float>, kind: WallSurfaceKind = .wall, need: HintNeed = .notSeen) -> HintTarget {
        HintTarget(segment: 0, kind: kind, need: need, centre: centre, normal: [0, 0, 1], area: 0.5)
    }

    private let camera = CoverageFixtures.camera(at: [0, 0, 0], lookingAt: [0, 0, -2])

    @Test func pointsSidewaysToANamedSurface() {
        let advice = StallCoach.advice(
            for: target(at: [-2, 0, -1], kind: .leftSideWall), map: SurfelMap(), camera: camera, isFarStage: false)
        #expect(advice.text == "Nothing new from here: step left to the left side wall")
    }

    @Test func aheadItSaysCloserFurtherOrBelowByWhatIsMissing() {
        let map = SurfelMap()
        let far = StallCoach.advice(for: target(at: [0, 0, -2], need: .closer), map: map, camera: camera, isFarStage: false)
        let near = StallCoach.advice(for: target(at: [0, 0, -0.6], need: .closer), map: map, camera: camera, isFarStage: false)
        let below = StallCoach.advice(
            for: target(at: [0, 0, -1], kind: .overhang, need: .fromBelow), map: map, camera: camera, isFarStage: false)

        #expect(far.move == .closer)
        #expect(near.move == .further)
        #expect(below.text == "Nothing new from here: film the overhang from below")
    }

    @Test func upAndDownArePointing() {
        let advice = StallCoach.advice(for: target(at: [0, 3, -1]), map: SurfelMap(), camera: camera, isFarStage: false)
        #expect(advice.move == .point(.up))
    }

    @Test func aRecessIsNamedAsSuch() {
        var recess = target(at: [2, 0, -1])
        recess.isConfined = true
        let advice = StallCoach.advice(for: recess, map: SurfelMap(), camera: camera, isFarStage: false)
        #expect(advice.text == "Nothing new from here: step right to the recess")
    }
}

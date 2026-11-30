import Foundation
import Testing
@testable import Blocwerk

/// The strips and the special areas move on when their measure stops rising for a minute.
struct StagePlateauTests {
    private func input(_ time: TimeInterval, sharp: Float, green: Float, special: Float = 5) -> StageInput {
        var summary = CoverageSummary()
        summary.area[.green] = green
        summary.area[.red] = 10 - green
        summary.mainArea = 10
        summary.mainSharpArea = sharp
        summary.mainGreenArea = green
        summary.sharpArea = sharp
        return StageInput(
            timestamp: time, cameraPosition: .zero, distance: 1, summary: summary, specialWeakArea: special)
    }

    private func run(_ tracker: inout StageTracker, from: Double, to: Double, sharp: Float, green: Float) {
        for step in Int(from * 5)..<Int(to * 5) {
            tracker.update(input(Double(step) / 5, sharp: sharp, green: green))
        }
    }

    @Test func flatStripsMoveOnAfterAMinute() throws {
        var tracker = StageTracker()
        tracker.skip()
        run(&tracker, from: 0, to: 59, sharp: 7, green: 6)
        #expect(!tracker.status.stripsFromTheSide)
        run(&tracker, from: 59, to: 61, sharp: 7, green: 6)
        #expect(tracker.status.stripsFromTheSide)
        #expect(tracker.status.movedOnAt != nil)
        run(&tracker, from: 61, to: 122, sharp: 7, green: 7.2)
        #expect(tracker.stage == .specialAreas)
        let movedOn = try #require(tracker.status.movedOnAt)
        #expect(movedOn > 120 && movedOn < 122)
    }

    @Test func aPauseDoesNotCountAsFlat() {
        var tracker = StageTracker()
        tracker.skip()
        run(&tracker, from: 0, to: 40, sharp: 7, green: 6)
        tracker.pause()
        // Two minutes of rest, then twenty seconds of filming: 60 s flat in all, not 180.
        run(&tracker, from: 160, to: 179, sharp: 7, green: 6)
        #expect(!tracker.status.stripsFromTheSide)
        run(&tracker, from: 179, to: 182, sharp: 7, green: 6)
        #expect(tracker.status.stripsFromTheSide)
    }

    @Test func slowGainKeepsTheStripsGoing() {
        var tracker = StageTracker()
        tracker.skip()
        for step in 0..<(300 * 5) {
            let time = Double(step) / 5
            // One point every 40 s: slow, but still gaining.
            let sharp = 5 + Float(time / 40) * 0.1
            tracker.update(input(time, sharp: min(sharp, 7.4), green: 4))
        }
        #expect(!tracker.status.stripsFromTheSide)
    }

    @Test func aSlowStartIsNotCutShort() {
        var tracker = StageTracker()
        tracker.skip()
        run(&tracker, from: 0, to: 120, sharp: 3, green: 1)
        #expect(tracker.stage == .closeStrips)
        #expect(!tracker.status.stripsFromTheSide)
    }

    @Test func theNextHintNamesWhatComes() {
        #expect(StageHint.movedOn(.specialAreas, fromTheSide: false).text.contains("Special"))
        #expect(StageHint.movedOn(.closeStrips, fromTheSide: true).text.contains("side"))
    }
}

struct HintHoldTests {
    private let left = HintTarget(segment: 1, kind: .wall, need: .notSeen, centre: [0, 1, -1], normal: [0, 0, 1], area: 1)
    private let right = HintTarget(segment: 2, kind: .wall, need: .notSeen, centre: [2, 1, -1], normal: [0, 0, 1], area: 1)

    private func hint(_ target: HintTarget, _ direction: HintDirection = .ahead) -> CaptureHint {
        .target(.thisArea, .notSeen, direction)
    }

    @Test func aNewTargetWaitsUntilTheShownOneHadFourSeconds() {
        var hold = HintHold()
        _ = hold.update(hint(left), target: left, at: 0)
        #expect(hold.update(hint(right), target: right, at: 1).target == left)
        #expect(hold.update(hint(right), target: right, at: 3.9).target == left)
        #expect(hold.update(hint(right), target: right, at: 4.1).target == right)
    }

    @Test func aFlickerDoesNotSwitch() {
        var hold = HintHold()
        _ = hold.update(hint(left), target: left, at: 0)
        for step in 0..<40 {
            let time = 5 + Double(step) * 0.2
            let wanted = step.isMultiple(of: 2) ? right : left
            #expect(hold.update(hint(wanted), target: wanted, at: time).target == left)
        }
    }

    @Test func twoAlternatingWishesStillReplaceAnOldHint() {
        let other = HintTarget(segment: 3, kind: .wall, need: .notSeen, centre: [4, 1, -1], normal: [0, 0, 1], area: 1)
        var hold = HintHold()
        _ = hold.update(hint(left), target: left, at: 0)
        var shown: HintTarget?
        for step in 0..<40 {
            let wanted = step.isMultiple(of: 2) ? right : other
            shown = hold.update(hint(wanted), target: wanted, at: 5 + Double(step) * 0.2).target
        }
        #expect(shown != left)
    }

    @Test func theSameTargetRewordsOnlyEveryFourSeconds() {
        var hold = HintHold()
        _ = hold.update(hint(left, .ahead), target: left, at: 0)

        #expect(hold.update(hint(left, .left), target: left, at: 0.2).hint == hint(left, .ahead))
        #expect(hold.update(hint(left, .left), target: left, at: 4.2).hint == hint(left, .left))
    }

    @Test func urgentHintsAndFinishedTargetsSwitchAtOnce() {
        var hold = HintHold()
        _ = hold.update(hint(left), target: left, at: 0)
        #expect(hold.update(.stepBack, target: nil, at: 0.4).hint == .stepBack)

        var done = HintHold()
        _ = done.update(hint(left), target: left, at: 0)
        #expect(done.update(hint(right), target: right, at: 0.4, isShownDone: { true }).target == right)
    }
}

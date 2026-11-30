import Testing
@testable import Blocwerk

struct GuidanceLogTests {
    private func update(stage: ScanStage = .farPass, hint: CaptureHint? = nil, slower: Bool = false) -> CoverageUpdate {
        var display = CoverageDisplay()
        display.stage.stage = stage
        var update = CoverageUpdate(display: display, hints: hint.map { [$0] } ?? [])
        update.isMovingTooFast = slower
        return update
    }

    @Test func logsEachChangeOnce() {
        var log = GuidanceLog()

        let first = log.changes(update(hint: .pointAtWall)).map(\.0)
        let same = log.changes(update(hint: .pointAtWall)).map(\.0)
        let next = log.changes(update(stage: .closeStrips, hint: .stepBack, slower: true)).map(\.0)
        let cleared = log.changes(update(stage: .closeStrips)).map(\.0)

        #expect(first == ["stage", "hint"])
        #expect(same.isEmpty)
        #expect(next == ["stage", "hint", "slower"])
        #expect(cleared == ["hint", "slower"])
    }

    @Test func noHintNamesTheLightAnyMore() {
        let hint = CaptureGuidance.hint(for: GuidanceInput(
            observation: FrameObservation(counted: true, seenPatches: 10, medianDistance: 1),
            exposureDuration: 1.0 / 500, target: nil))

        #expect(hint == nil)
    }
}

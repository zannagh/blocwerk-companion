import Testing
@testable import Blocwerk

struct ScanGuideTests {
    @Test func howToScanHasSixToEightLinesCoveringTheStagesAndTips() {
        let lines = ScanGuide.lines
        #expect((6...8).contains(lines.count))
        #expect(lines[0].contains("2.5–3 m"))
        #expect(lines[1].contains("0.8–1.2 m") && lines[1].contains("30°"))
        #expect(lines[2].contains("recess") && lines[2].contains("from below"))
        #expect(lines[3].contains("where you started"))
        #expect(lines.contains("Move the phone sideways, don't swing it."))
    }

    @Test func thePreScanStepsAreTheGuidesStages() {
        #expect(ScanSteps.steps == ScanGuide.stageLines)
        #expect(ScanGuide.pages.map(\.picture) == ScanGuide.Picture.allCases)
    }

    @Test func everyStageHasATitleAndAnInstruction() {
        for stage in ScanStage.allCases {
            #expect(!stage.title.isEmpty)
            #expect(!stage.instruction(fromTheSide: false).isEmpty)
        }
        #expect(ScanStage.closeStrips.instruction(fromTheSide: true).contains("30°"))
    }
}

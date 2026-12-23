import Foundation
import Testing
@testable import Blocwerk

/// Grades between two neighbours of the scale, and what the instance says when it saved one differently.
@MainActor
struct InBetweenGradeTests {
    @Test func theLaddersAndBothScales() {
        #expect(InBetweenGrades.fontLadder.prefix(3) == ["3", "3/3+", "3+"])
        #expect(InBetweenGrades.vLadder.prefix(3) == ["VB", "VB/0-", "V0-"])
        #expect(GradeScale.label("6B+/6C", usesFont: false) == "V4+/5")
        #expect(GradeScale.label("V4+/5", usesFont: true) == "6B+/6C")
        #expect(GradeScale.label("5+/6A", usesFont: false) == "V2")
        #expect(GradeScale.isFont("V4+/5") == false && GradeScale.isFont("6B+/6C") == true)
        #expect(InBetweenGrades.neighbours("V2/3")! == ("6A", "6A+"))
        #expect(GradeScoring.score("6B+/6C") == (6500 + 6670) / 2)
        #expect(GradeScoring.score("V4+/5") == GradeScoring.score("6B+/6C"))
    }

    @Test(arguments: ["6B+", "6C", "V5"])
    func aFilterForEitherNeighbourFindsIt(grade: String) {
        let family = BoulderFamily(
            variantCount: 0, gradeRange: "6B+/6C", lowestScore: 0, grades: ["6B+/6C"], variantNames: [], variantIds: [],
            circuit: nil, circuitVariants: [])
        let (min, max) = (BoulderFamilies.lowestOf(grade), BoulderFamilies.highestOf(grade))
        #expect(BoulderFamilies.matchesGradeRange(family, min: min, max: max))
        #expect(!BoulderFamilies.matchesGradeRange(family, min: BoulderFamilies.lowestOf("7A"), max: nil))
        #expect(BoulderFamilies.highestOf("V2") == GradeScoring.score("6A"))
    }

    @Test func aPickerOffersTheGradeItOpenedWithWhateverTheWallAllows() {
        let whole = GradeScale.offered(usesFont: true, inBetween: false, keeping: ["6B+/6C"])
        let place = whole.firstIndex(of: "6B+/6C")!
        #expect(whole[place - 1] == "6B+" && whole[place + 1] == "6C")
        #expect(GradeScale.offered(usesFont: true, inBetween: false) == GradeScale.fontGrades)
        #expect(GradeScale.offered(usesFont: false, inBetween: true) == InBetweenGrades.vLadder)
        #expect(GradeScale.offered(usesFont: false, inBetween: false, keeping: ["6B+/6C"]).contains("V4+/5"))
    }

    @Test func theWallSaysWhetherItAllowsThem() throws {
        let wall = #"{"v":1,"wallId":"11111111-1111-1111-1111-111111111111","name":"W","angle":0,"generation":0,"panels":[]"#
        let old = try DocumentDecoder.decode(WallDocument.self, from: Data((wall + "}").utf8))
        let new = try DocumentDecoder.decode(WallDocument.self, from: Data((wall + #","inBetweenGrades":true}"#).utf8))
        #expect(old.inBetweenGrades != true && new.inBetweenGrades == true)
    }

    @Test func theInstancesSentenceReachesTheQueueOnce() async {
        let body = Data(#"{"applied":true,"result":{"notice":"Saved as 6B+."}}"#.utf8)
        #expect(HTTPMarkWriter.outcome(status: 200, body: body) == .noted("Saved as 6B+."))
        let plain = Data(#"{"applied":true,"result":{"notice":null}}"#.utf8)
        #expect(HTTPMarkWriter.outcome(status: 200, body: plain) == .applied)
        let queue = MarkQueue(writer: ScriptedMarkWriter([.noted("Saved as 6B+.")]), file: nil)
        queue.add(QueuedMark(wallId: UUID(), boulderId: UUID(), action: .setFavorite(true)))
        await queue.settle()
        #expect(queue.entries.isEmpty)
        #expect(queue.takeNotice() == "Saved as 6B+.")
        #expect(queue.takeNotice() == nil)
    }
}

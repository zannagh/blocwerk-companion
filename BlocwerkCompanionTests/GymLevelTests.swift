import Foundation
import Testing
@testable import Blocwerk

/// A gym's own grades: what is shown instead of the grade, and what a form sends about level and grade.
struct GymLevelTests {
    private static let three = GradeLevel(id: UUID(), name: "3", from: "5", to: "6A", countsAs: "5+")
    private static let top = GradeLevel(id: UUID(), name: "8", from: "7B", to: nil, countsAs: "7B")

    private static func level(_ level: GradeLevel, exact: Bool) -> BoulderLevel {
        BoulderLevel(id: level.id, name: level.name, from: level.from, to: level.to, exact: exact)
    }

    private static func detail(grade: String, exact: Bool) -> SectionBoulderDetail {
        var boulder = SectionBoulderDetail(
            id: UUID(), gymId: UUID(), gymName: "", sectionId: UUID(), sectionName: "Cave", isSectionClosed: false,
            name: "Splinter", grade: grade, holdColor: "red", setOn: nil, rule: nil, isArchived: false, isTakenDown: false,
            addedBy: nil, addedByMe: false, mayTakePart: true, mayModerate: false, shownAs: .unknown,
            rating: SectionBoulderRating(average: nil, count: 0, mine: nil), logs: [])
        (boulder.level, boulder.levels) = (level(three, exact: exact), [three, top])
        return boulder
    }

    @Test func theLevelsNameStandsForTheGrade() {
        let level = Self.level(Self.three, exact: false)
        #expect(BoulderLevel.shown(grade: "5+", level: level, usesFont: true) == "3")
        #expect(BoulderLevel.shown(grade: "5+", level: nil, usesFont: true) == "5+")
        #expect(BoulderLevel.shown(grade: nil, level: nil, usesFont: true) == nil)
    }

    @Test func theRangeSaysWhereAnOwnGradeLiesOutside() {
        #expect(Self.level(Self.three, exact: false).text(grade: "5+", usesFont: true) == "Level 3: 5 to 6A")
        #expect(Self.level(Self.three, exact: true).side(of: "6B") == "hard")
        #expect(Self.level(Self.three, exact: true).side(of: "4+") == "soft")
        #expect(Self.level(Self.three, exact: true).side(of: "6A") == nil)
        #expect(Self.level(Self.three, exact: false).side(of: "7A") == nil)
        #expect(Self.level(Self.top, exact: true).side(of: "8A") == nil)
        #expect(Self.level(Self.top, exact: false).text(grade: "7B", usesFont: true) == "Level 8: at least 7B")
    }

    @Test func aNewBoulderNeedsALevelAndNoGrade() {
        var form = SectionBoulderForm(usesFont: true, levels: [Self.three, Self.top])
        form.color = "red"
        #expect(!form.isComplete)
        form.pick(level: Self.three.id)
        #expect(form.isComplete)
        #expect(form.input()?.levelId == Self.three.id)
        #expect(form.input()?.grade == nil)
    }

    @Test func anUnchangedBoulderSendsNeitherLevelNorGrade() {
        let form = SectionBoulderForm(of: Self.detail(grade: "6A", exact: true), usesFont: true)
        #expect(form.grade.label == "6A")
        #expect(form.input()?.levelId == nil)
        #expect(form.input()?.grade == nil)
    }

    @Test func aRoughGradeIsNotShownAsPicked() {
        #expect(SectionBoulderForm(of: Self.detail(grade: "5+", exact: false), usesFont: true).grade.label == nil)
    }

    @Test func anotherLevelLeavesTheGradeBehindAndBackIsUnchanged() {
        var form = SectionBoulderForm(of: Self.detail(grade: "6A", exact: true), usesFont: true)
        form.pick(level: Self.top.id)
        #expect(form.input()?.levelId == Self.top.id)
        #expect(form.input()?.grade == nil)
        form.pick(level: Self.three.id)
        #expect(form.input()?.levelId == nil)
    }

    @Test func aGradePickedOrTakenOffGoesWithItsLevel() {
        var form = SectionBoulderForm(of: Self.detail(grade: "6A", exact: true), usesFont: true)
        form.pick(grade: "6B")
        #expect(form.input()?.levelId == Self.three.id)
        #expect(form.input()?.grade == "6B")
        form.pick(grade: nil)
        #expect(form.input()?.levelId == Self.three.id)
        #expect(form.input()?.grade == nil)
    }

    @Test func backOnItsLevelTheOwnGradeIsBack() {
        var form = SectionBoulderForm(of: Self.detail(grade: "6A", exact: true), usesFont: true)
        form.pick(level: Self.top.id)
        #expect(form.grade.label == nil)
        form.offer([Self.three])
        #expect(form.levelId == Self.three.id && form.grade.label == "6A")
        #expect(form.input()?.levelId == nil && form.input()?.grade == nil)
    }

    @Test func aDotHoldsTheStartOfALongName() {
        let level = BoulderLevel(id: UUID(), name: "Yellow", from: "4", to: "5", exact: false)
        #expect(BoulderLevel.onDot(grade: "4+", level: level, usesFont: true) == "Yel")
        #expect(BoulderLevel.onDot(grade: "6A/6A+", level: nil, usesFont: true) == "6A/6A+")
    }

    @Test func aLevelTheGymNoLongerOffersIsLetGo() {
        var form = SectionBoulderForm(usesFont: true, levels: [Self.three])
        form.pick(level: Self.three.id)
        form.offer([Self.top])
        #expect(form.levelId == nil)
        form.offer(nil)
        #expect(form.levels == nil)
    }

    @Test func aGymWithoutLevelsKeepsAPickedGradeAfterARefusal() {
        var new = SectionBoulderForm(usesFont: true)
        new.color = "red"
        new.pick(grade: "6B")
        new.offer(nil)
        #expect(new.grade.label == "6B" && new.input()?.grade == "6B")

        var plain = Self.detail(grade: "6A", exact: true)
        (plain.level, plain.levels) = (nil, nil)
        var edit = SectionBoulderForm(of: plain, usesFont: true)
        edit.pick(grade: "6B")
        edit.offer(nil)
        #expect(edit.input()?.grade == "6B")
    }

    @Test func aBoulderWithoutALevelKeepsItsPickedGradeWhenLevelsAppear() {
        var plain = Self.detail(grade: "6A", exact: true)
        plain.level = nil
        var edit = SectionBoulderForm(of: plain, usesFont: true)
        edit.pick(grade: "6B")
        edit.offer([Self.three, Self.top])
        #expect(edit.grade.label == "6B" && edit.input()?.grade == "6B")
    }

    @Test func similarAsksByLevelWithOrWithoutAGrade() {
        let path = GymPaths.similar(grade: nil, levelId: Self.three.id, holdColor: "red", in: UUID(), of: UUID())
        #expect(path.contains("/similar?levelId=\(WallPaths.id(Self.three.id))&holdColor=red"))
    }

    @Test func aBoulderDecodesItsLevel() throws {
        let json = """
            {"id":"\(UUID().uuidString)","name":"Splinter","grade":"5+","holdColor":"red","setOn":null,"rule":null,
             "isTakenDown":false,"myBest":null,
             "level":{"id":"\(Self.three.id.uuidString)","name":"3","from":"5","to":"6A","exact":false}}
            """
        let boulder = try DocumentDecoder.decode(SectionBoulder.self, from: Data(json.utf8))
        #expect(boulder.level == Self.level(Self.three, exact: false))
    }
}

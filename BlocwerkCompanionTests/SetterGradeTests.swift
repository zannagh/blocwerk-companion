import Foundation
import Testing
@testable import Blocwerk

/// The setter's grade picker, through the type it binds to: the scale changes the label, and only a pick changes the
/// grade that is sent.
@MainActor
struct SetterGradeTests {
    @Test func theScaleChangesOnlyTheLabel() {
        var choice = SetterGradeChoice(opened: "6A")
        #expect(choice.usesFont && choice.label == "6A")
        choice.usesFont = false
        #expect(choice.label == "V2" && choice.grade == "6A")
        choice.usesFont = true
        #expect(choice.label == "6A" && choice.grade == "6A")
    }

    @Test func itOpensOnTheGradesOwnScale() {
        var vGrade = SetterGradeChoice(opened: "V3")
        #expect(!vGrade.usesFont)
        vGrade.usesFont = true
        #expect(vGrade.label == "6A+" && vGrade.grade == "V3")
        #expect(SetterGradeChoice(opened: nil).usesFont)
        #expect(SetterGradeChoice(opened: "project").label == "project")
    }

    @Test func aPickIsKeptAsPicked() {
        var choice = SetterGradeChoice(opened: "6A")
        choice.label = "5+"
        choice.usesFont = false
        #expect(choice.label == "V2" && choice.grade == "5+")
        choice.label = "V3"
        #expect(choice.grade == "V3")
        choice.label = nil
        #expect(choice.grade == nil)
    }

    /// The menu may report the label that is already shown, and a second pick may go back to the opened one.
    @Test func aLabelThatReadsAsTheGradeIsThatGrade() {
        var choice = SetterGradeChoice(opened: "6A")
        choice.usesFont = false
        choice.label = "V2"
        #expect(choice.grade == "6A")
        choice.label = "V3"
        choice.label = "V2"
        #expect(choice.grade == "6A")
    }

    @Test func aReviseThatOnlySwitchedTheScaleSendsNoGrade() async throws {
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .revise(WallFixtureIDs.pinky))
        model.prepare(with: try await FixtureWallDataSource().wall(WallFixtureIDs.wide))
        model.grade = "6A"
        let original = model.draft(isDraft: false)
        var choice = SetterGradeChoice(opened: model.grade)
        for font in [false, true, false] {
            choice.usesFont = font
            model.grade = choice.grade
            let body = SetterRequest.revise(
                model.draft(isDraft: false), original: original, wallId: WallFixtureIDs.wide, requestId: UUID()).2
            #expect(body["grade"] == nil)
        }
        choice.label = "V3"
        model.grade = choice.grade
        let picked = SetterRequest.revise(
            model.draft(isDraft: false), original: original, wallId: WallFixtureIDs.wide, requestId: UUID()).2
        #expect(picked["grade"] == .string("V3"))
    }

    @Test(arguments: [nil, WallFixtureIDs.pinky])
    func aNewBoulderOrVariantSendsTheGradeAsPicked(origin: UUID?) async throws {
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .create(variantOf: origin))
        model.prepare(with: try await FixtureWallDataSource().wall(WallFixtureIDs.wide))
        var choice = SetterGradeChoice(opened: model.grade)
        choice.usesFont = true
        choice.label = "6A"
        choice.usesFont = false
        model.grade = choice.grade
        #expect(choice.label == "V2")
        let body = SetterRequest.create(model.draft(isDraft: false), wallId: WallFixtureIDs.wide, requestId: UUID()).2
        #expect(body["grade"] == .string("6A"))
    }
}

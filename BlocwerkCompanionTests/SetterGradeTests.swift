import Foundation
import Testing
@testable import Blocwerk

/// The setter's grade picker: the scale changes the label, and only a pick changes the grade that is sent.
@MainActor
struct SetterGradeTests {
    @Test func theScaleChangesOnlyTheLabel() {
        let choice = SetterGradeChoice(opened: "6A")
        #expect(choice.label("6A", font: false) == "V2")
        #expect(choice.label("6A", font: true) == "6A")
        #expect(choice.label("V3", font: true) == "6A+")
        #expect(choice.label("project", font: false) == "project")
        #expect(choice.label(nil, font: true) == nil)
    }

    @Test func aPickIsKeptAsPicked() {
        let choice = SetterGradeChoice(opened: "6A")
        #expect(choice.picking("V3", over: "6A", font: false) == "V3")
        #expect(choice.picking("5+", over: "6A", font: true) == "5+")
        #expect(choice.picking(nil, over: "6A", font: true) == nil)
        #expect(SetterGradeChoice().picking("V2", over: nil, font: false) == "V2")
    }

    /// The menu may report the label that is already shown.
    @Test func theLabelAlreadyShownChangesNothing() {
        #expect(SetterGradeChoice().picking("V2", over: "6A", font: false) == "6A")
        #expect(SetterGradeChoice(opened: "6A").picking("V2", over: "5+", font: false) == "5+")
    }

    @Test func goingBackToTheOpenedLabelGivesTheOpenedGrade() {
        #expect(SetterGradeChoice(opened: "6A").picking("V2", over: "V3", font: false) == "6A")
    }

    @Test(arguments: [nil, WallFixtureIDs.pinky])
    func aNewBoulderOrVariantSendsTheGradeAsPicked(origin: UUID?) async throws {
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .create(variantOf: origin))
        model.prepare(with: try await FixtureWallDataSource().wall(WallFixtureIDs.wide))
        let choice = SetterGradeChoice(opened: model.grade)
        model.grade = choice.picking("6A", over: model.grade, font: true)
        #expect(choice.label(model.grade, font: false) == "V2")
        let body = SetterRequest.create(model.draft(isDraft: false), wallId: WallFixtureIDs.wide, requestId: UUID()).2
        #expect(body["grade"] == .string("6A"))
    }
}

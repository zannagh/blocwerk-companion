import Foundation
import Testing
@testable import Blocwerk

/// The setter's circuit: what the form holds, what it sends, and what a queue stored before circuits still reads.
@MainActor
struct SetterLapGradesTests {
    @Test func aQueueStoredBeforeCircuitsStillDecodes() throws {
        let draft = """
        {"id":"11111111-1111-1111-1111-111111111111","name":"Crimpy","grade":"6A","isDraft":false,\
        "kickboardFootholdsOn":true,"handsFollowFeet":true,"noMatch":false,"styles":0,"holds":[]}
        """
        let request = "22222222-2222-2222-2222-222222222222"
        for json in [
            #"{"createBoulder":{"_0":\#(draft),"requestId":"\#(request)"}}"#,
            #"{"reviseBoulder":{"_0":\#(draft),"original":\#(draft),"requestId":"\#(request)"}}"#,
        ] {
            let action = try JSONDecoder().decode(MarkAction.self, from: Data(json.utf8))
            let mark = QueuedMark(wallId: UUID(), boulderId: UUID(), action: action)
            let body = try #require(MarkRequest(mark).body)
            #expect(body["clientRequestId"] != nil && body["lapGrades"] == nil)
        }
    }

    @Test func aReviseSendsLapGradesOnlyWhenTheyChangeAndRemovesThemWithAnEmptyList() async throws {
        let model = try await revised()
        #expect(model.lapGrades == ["6C", "7A"] && model.isCircuit)
        let original = model.draft(isDraft: false)
        #expect(revise(model, original)["lapGrades"] == nil)
        model.addLap()
        #expect(revise(model, original)["lapGrades"] == .array([.string("6C"), .string("7A"), .string("7A")]))
        model.setCircuit(false)
        #expect(revise(model, original)["lapGrades"] == .array([]))
        model.setCircuit(true)
        #expect(model.lapGrades == ["6B"])
        model.grade = nil
        #expect(!model.isCircuit)
        #expect(revise(model, original)["lapGrades"] == .array([]))
        #expect(revise(model, original)["grade"] == .string(""))
    }

    @Test func aNewBoulderSendsThemOnlyAsACircuitAndAVariantStartsWithTheOriginals() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let fresh = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .create(variantOf: nil))
        fresh.prepare(with: wall)
        fresh.grade = "6A"
        #expect(create(fresh)["lapGrades"] == nil)
        fresh.setCircuit(true)
        #expect(create(fresh)["lapGrades"] == .array([.string("6A")]))
        let variant = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .create(variantOf: WallFixtureIDs.pinky))
        variant.prepare(with: wall)
        #expect(create(variant)["lapGrades"] == .array([.string("6C"), .string("7A")]))
        variant.setCircuit(false)
        #expect(create(variant)["lapGrades"] == nil)
    }

    @Test func switchingTheScaleKeepsTheStoredLapGrade() async throws {
        let model = try await revised()
        model.lapGrades = ["6A"]
        model.usesFont = false
        model.pickLapGrade("V2", at: 0)
        #expect(model.lapGrades == ["6A"])
        model.pickLapGrade("V3", at: 0)
        #expect(model.lapGrades == ["V3"])
    }

    @Test func atMostNineteenLapGradesAndAFallIsNoticed() async throws {
        let model = try await revised()
        #expect(!model.lapGradesFall)
        for _ in 0..<30 {
            model.addLap()
        }
        #expect(model.lapGrades.count == 19 && !model.canAddLap)
        model.lapGrades = ["5"]
        #expect(model.lapGradesFall)
        model.removeLastLap()
        #expect(model.lapGrades == ["5"])
    }

    private func revised() async throws -> BoulderEditorModel {
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .revise(WallFixtureIDs.pinky))
        model.prepare(with: try await FixtureWallDataSource().wall(WallFixtureIDs.wide))
        return model
    }

    private func revise(_ model: BoulderEditorModel, _ original: BoulderDraft) -> [String: JSONValue] {
        SetterRequest.revise(model.draft(isDraft: false), original: original, wallId: WallFixtureIDs.wide, requestId: UUID()).2
    }

    private func create(_ model: BoulderEditorModel) -> [String: JSONValue] {
        SetterRequest.create(model.draft(isDraft: false), wallId: WallFixtureIDs.wide, requestId: UUID()).2
    }
}

import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct SetterTests {
    @Test func namesAreNotTakenAndVariantsCount() {
        var random = SeededRandom(seed: 7)
        let first = BoulderNames.generate(taken: [], using: &random)
        #expect(first.split(separator: " ").count >= 2)
        #expect(BoulderNames.variant(of: "Crimpy", taken: []) == "Crimpy Variant")
        #expect(BoulderNames.variant(of: "Crimpy", taken: ["crimpy variant"]) == "Crimpy Variant 2")
        #expect(BoulderNames.variant(of: "Crimpy Variant 2", taken: ["Crimpy Variant"]) == "Crimpy Variant 2")
    }

    @Test func aCrowdedWallGetsANumberedName() {
        // Every adjective-noun pair is taken: the generator must still end, with a number.
        let all = BoulderNameWords.adjectives.flatMap { a in BoulderNameWords.nouns.map { "\(a) \($0)" } }
        var random = SeededRandom(seed: 3)
        let name = BoulderNames.generate(taken: all, using: &random)
        #expect(name.hasSuffix(" 2"))
    }

    @Test func quadrantsGiveTheWebsRoles() {
        #expect(HoldQuadrant.foot.role == HoldRole(kind: .normal, usage: .footOnly))
        #expect(HoldQuadrant.middle.role == HoldRole(kind: .normal, usage: .handAndFoot))
        #expect(HoldQuadrant(HoldRole(kind: .normal, usage: .handOnly)) == .middle)
        #expect(HoldQuadrant(HoldRole(kind: .top, usage: .footOnly)) == .top)
    }

    @Test func aNewBoulderGetsAFreeNameAndNeedsHolds() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .create(variantOf: nil))
        model.prepare(with: wall)
        #expect(model.title == "Create Boulder")
        #expect(!model.takenNames.contains(model.name))
        #expect(model.canSaveDraft && !model.canPublish)
        let hold = try #require(wall.holds?.holds.first)
        model.choose(.start, for: hold.id)
        #expect(model.canPublish)
        let draft = model.draft(isDraft: false)
        #expect(draft.holds == [DraftHold(holdId: hold.id, type: .start, usage: .handAndFoot)])
        #expect(draft.variantOf == nil && !draft.isDraft)
        model.remove(hold.id)
        #expect(!model.canPublish)
    }

    @Test func aVariantStartsFromItsOrigin() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.variants)
        let origin = try #require(wall.visibleBoulders.first { $0.name == "Family parent" })
        let model = BoulderEditorModel(wallId: WallFixtureIDs.variants, mode: .create(variantOf: origin.id))
        model.prepare(with: wall)
        #expect(model.title == "Add Variant")
        #expect(model.variantOrigin == "Family parent")
        #expect(model.name == "Family parent Variant")
        #expect(model.grade == origin.grade)
        #expect(model.picks.count == origin.holds.count)
        let draft = model.draft(isDraft: false)
        #expect(draft.variantOf == origin.id && draft.id != origin.id)
    }

    @Test func aReviseKeepsTheBoulderAndItsRules() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .revise(WallFixtureIDs.pinky))
        model.prepare(with: wall)
        #expect(model.title == "Revise Boulder")
        #expect(model.name == "Pinky To(e) Pinky" && model.grade == "6B")
        #expect(model.picks.count == 6)
        #expect(model.draft(isDraft: false).id == WallFixtureIDs.pinky)
        #expect(model.start?.col == 0)
    }

    @Test func requestsFollowTheOfflineBodies() throws {
        let wallId = UUID()
        let hold = DraftHold(holdId: UUID(), type: .top, usage: .handAndFoot)
        let draft = BoulderDraft(
            id: UUID(), name: "Crimpy", grade: "6A", isDraft: true, footColorOnly: nil, customRule: "Sit start",
            styles: 3, holds: [hold], variantOf: UUID())
        let request = UUID()
        let (method, path, body) = SetterRequest.create(draft, wallId: wallId, requestId: request)
        #expect(method == "POST" && path == "/api/v1/walls/\(WallPaths.id(wallId))/boulders")
        #expect(body["clientRequestId"] == .string(WallPaths.id(request)))
        #expect(body["isDraft"] == .bool(true) && body["styles"] == .number(3))
        #expect(body["holds"] == .array([.object([
            "holdId": .string(WallPaths.id(hold.holdId)), "type": .string("Top"), "usage": .string("HandAndFoot"),
        ])]))
        #expect(body["variantOfBoulderId"] == .string(WallPaths.id(draft.variantOf!)))
        let (reviseMethod, revisePath, reviseBody) = SetterRequest.revise(
            draft, original: nil, wallId: wallId, requestId: request)
        #expect(reviseMethod == "PUT" && revisePath.hasSuffix("/boulders/\(WallPaths.id(draft.id))"))
        #expect(reviseBody["footColorOnly"] == .string(""))
        #expect(reviseBody["id"] == nil && reviseBody["isDraft"] == nil)
        #expect(reviseBody["setters"] == nil && body["setters"] == nil)
        let encoded = String(decoding: try JSONEncoder().encode(body), as: UTF8.self)
        #expect(encoded.contains(#""footColorOnly":null"#))
        // The server binds `styles` as an int: 3, never 3.0.
        #expect(encoded.contains(#""styles":3"#) && !encoded.contains(#""styles":3."#))
    }

    @Test func aReviseSendsOnlyWhatChanged() {
        let hold = DraftHold(holdId: UUID(), type: .top, usage: .handAndFoot)
        let loaded = BoulderDraft(
            id: UUID(), name: "Crimpy", grade: "6A", isDraft: false, footColorOnly: "#ff0000", customRule: "Sit start",
            styles: 3, holds: [hold], variantOf: nil)
        let request = UUID()
        func body(_ draft: BoulderDraft) -> [String: JSONValue] {
            SetterRequest.revise(draft, original: loaded, wallId: UUID(), requestId: request).2
        }
        #expect(body(loaded) == ["clientRequestId": .string(WallPaths.id(request))])
        var renamed = loaded
        renamed.name = "Crimpier"
        renamed.styles = 0
        #expect(Set(body(renamed).keys) == ["clientRequestId", "name", "styles"])
        #expect(body(renamed)["styles"] == .number(0))
        var cleared = loaded
        cleared.grade = nil
        cleared.footColorOnly = nil
        cleared.customRule = nil
        #expect(body(cleared)["grade"] == .string("") && body(cleared)["footColorOnly"] == .string(""))
        #expect(body(cleared)["customRule"] == .string("") && body(cleared)["holds"] == nil)
        var moved = loaded
        moved.holds = [DraftHold(holdId: hold.holdId, type: .start, usage: .handAndFoot)]
        #expect(Set(body(moved).keys) == ["clientRequestId", "holds"])
        var draft = loaded
        draft.isDraft = true
        #expect(body(draft)["holds"] != nil)
    }

    @Test func aTapFindsTheTopmostHold() throws {
        let base = HoldsDocumentHold(
            id: UUID(), panelId: nil, generation: 0, x: 0.5, y: 0.5, radius: 0.1, color: nil, category: "Hand",
            handType: nil, onKickboard: false, isVirtual: false, kept: false, stackedOn: nil, shape: nil,
            control: nil, holes: nil)
        let stacked = HoldsDocumentHold(
            id: UUID(), panelId: nil, generation: 0, x: 0.5, y: 0.5, radius: 0.03, color: nil, category: "Hand",
            handType: nil, onKickboard: false, isVirtual: false, kept: false, stackedOn: base.id, shape: nil,
            control: nil, holes: nil)
        let size = CGSize(width: 200, height: 100)
        #expect(PickerOverlay.hold(at: CGPoint(x: 100, y: 50), in: size, among: [base, stacked])?.id == stacked.id)
        #expect(PickerOverlay.hold(at: CGPoint(x: 115, y: 50), in: size, among: [base, stacked])?.id == base.id)
        #expect(PickerOverlay.hold(at: CGPoint(x: 199, y: 1), in: size, among: [base, stacked]) == nil)
    }

    @Test func stylesReadFromTheirNames() {
        #expect(BoulderStyleFlags.value(of: ["Tension", "power"]) == 17)
        #expect(BoulderStyleFlags.value(of: ["Nope"]) == 0)
    }
}

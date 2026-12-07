import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct BoulderTagsBylineTests {
    private let ann = UUID()
    private let ben = UUID()
    private let cat = UUID()

    private var members: [WallMember] {
        [(ann, "Ann"), (ben, "Ben"), (cat, "Cat")].map {
            WallMember(userId: $0.0, name: $0.1, avatarUrl: nil, role: "Member", isOwner: false, joinedAt: Date())
        }
    }

    private func meta(creator: UUID?, setters: [UUID]) -> BoulderMeta {
        BoulderMeta(
            boulderId: UUID(), createdByUserId: creator, setterIds: setters, hasBetaVideo: false, needsReview: false,
            canEdit: true)
    }

    @Test func settersAndCreatorAreNamedAsOnTheWeb() {
        #expect(BoulderByline.text(setBy: "x", meta: meta(creator: cat, setters: [ann]), members: members)
            == "Set by Ann · added by Cat")
        #expect(BoulderByline.text(setBy: "x", meta: meta(creator: cat, setters: [ann, ben]), members: members)
            == "Set by Ann & Ben · added by Cat")
        #expect(BoulderByline.text(setBy: "x", meta: meta(creator: ann, setters: [ann, ben, cat]), members: members)
            == "Set by Ann, Ben & Cat · added by Ann")
    }

    @Test func aSetterWhoAddedTheBoulderIsNamedTwiceAsOnTheWeb() {
        #expect(BoulderByline.text(setBy: "x", meta: meta(creator: cat, setters: [cat]), members: members)
            == "Set by Cat · added by Cat")
    }

    @Test func aRefusedChipSaveGoesBackAndSaysWhy() async {
        let edits = BoulderTagEdits()
        guard let previous = edits.begin(.styles, to: 3) else {
            Issue.record("the first tap starts a save")
            return
        }
        #expect(edits.shown(.styles) == 3 && edits.isSaving)
        // A second tap while the first is saving is refused at once.
        #expect(edits.begin(.styles, to: 7) == nil)
        await edits.finish(.styles, 3, previous: previous, save: { _ in throw BoulderActionError.refused("Not yours.") }) {}
        #expect(edits.shown(.styles) == nil)
        #expect(edits.failure == "Not yours.")
        #expect(!edits.isSaving)
    }

    @Test func aSavedChipKeepsItsValueUntilTheWallIsReadAgain() async {
        let edits = BoulderTagEdits()
        var reloaded = false
        let previous = edits.begin(.holdTypes, to: 2) ?? nil
        await edits.finish(.holdTypes, 2, previous: previous, save: { _ in }) { reloaded = true }
        #expect(edits.shown(.holdTypes) == 2 && reloaded && edits.failure == nil)
        edits.reset()
        #expect(edits.shown(.holdTypes) == nil)
    }

    @Test func withoutSettersItIsTheCreatorOrTheWebsPlaceholder() {
        #expect(BoulderByline.text(setBy: "x", meta: meta(creator: ben, setters: []), members: members) == "by Ben")
        #expect(BoulderByline.text(setBy: "x", meta: meta(creator: nil, setters: []), members: members) == "by Ghost")
    }

    @Test func aNameTheAppCannotReadKeepsTheDocumentsByline() {
        let gone = UUID()
        #expect(BoulderByline.text(setBy: "Pia", meta: nil, members: members) == "by Pia")
        #expect(BoulderByline.text(setBy: "Pia", meta: meta(creator: cat, setters: [ann]), members: nil) == "by Pia")
        #expect(BoulderByline.text(setBy: "Pia", meta: meta(creator: cat, setters: [gone]), members: members) == "by Pia")
        #expect(BoulderByline.text(setBy: "Pia", meta: meta(creator: gone, setters: []), members: members) == "by Pia")
        #expect(BoulderByline.text(setBy: "Pia", meta: meta(creator: gone, setters: [ann]), members: members) == "by Pia")
    }

    @Test func aReviseSendsHoldTypesOnlyWhenTheyChanged() {
        let loaded = BoulderDraft(
            id: UUID(), name: "Crimpy", grade: "6A", isDraft: false, styles: 0, holdTypes: ["Crimp"], holds: [])
        let request = UUID()
        func body(_ draft: BoulderDraft) -> [String: JSONValue] {
            SetterRequest.revise(draft, original: loaded, wallId: UUID(), requestId: request).2
        }
        #expect(body(loaded)["holdTypes"] == nil)
        var changed = loaded
        changed.holdTypes = ["Crimp", "Heel hook"]
        #expect(body(changed)["holdTypes"] == .array([.string("Crimp"), .string("Heel hook")]))
        var cleared = loaded
        cleared.holdTypes = []
        #expect(body(cleared)["holdTypes"] == .array([]))
        let create = BoulderDraft(id: UUID(), name: "New", grade: nil, isDraft: false, holds: [])
        #expect(SetterRequest.create(create, wallId: UUID(), requestId: request).2["holdTypes"] == nil)
    }

    @Test func holdTypeLabelsFollowThePickersOrder() {
        let flags = BoulderHoldTypeFlags.value(of: ["heel-hook", "Crimp"])
        #expect(BoulderHoldTypeFlags.labels(of: flags) == ["Crimp", "Heel hook"])
    }

    @Test func theReviseFormSeedsAndSendsTheBouldersHoldTypes() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .revise(WallFixtureIDs.pinky))
        model.prepare(with: wall)
        #expect(model.draft(isDraft: false).holdTypes == [])
        model.holdTypes = BoulderHoldTypeFlags.value(of: ["Pinch"])
        #expect(model.draft(isDraft: false).holdTypes == ["Pinch"])
    }
}

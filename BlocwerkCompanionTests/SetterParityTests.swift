import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct SetterParityTests {
    private let hold = DraftHold(holdId: UUID(), type: .top, usage: .handAndFoot)

    private func member(_ id: UUID, _ name: String) -> WallMember {
        WallMember(userId: id, name: name, avatarUrl: nil, role: "Member", isOwner: false, joinedAt: Date())
    }

    @Test func aCreateSendsTheTickedSettersWithTheReaderFirstTicked() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .create(variantOf: nil))
        model.prepare(with: wall)
        #expect(model.setterList == nil)
        let reader = UUID()
        let other = UUID()
        model.offerSetters([member(reader, "Me"), member(other, "Jo")], reader: reader)
        #expect(model.setterList == [reader])
        model.setSetter(other, on: true)
        let body = SetterRequest.create(model.draft(isDraft: false), wallId: WallFixtureIDs.wide, requestId: UUID()).2
        let sent = [reader, other].sorted { $0.uuidString < $1.uuidString }.map { JSONValue.string(WallPaths.id($0)) }
        #expect(body["setters"] == .array(sent))
    }

    @Test func aHiddenAccountIsOfferedAsSetterOnlyToItself() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .create(variantOf: nil))
        model.prepare(with: wall)
        let reader = UUID()
        var hidden = member(UUID(), "Tester")
        hidden.isHidden = true
        model.offerSetters([member(reader, "Me"), hidden], reader: reader)
        #expect(model.setterOptions.map(\.userId) == [reader])
        model.offerSetters([member(reader, "Me"), hidden], reader: hidden.userId)
        #expect(model.setterOptions.count == 2)
    }

    @Test func aReviseSendsSettersOnlyOnceTicked() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .revise(WallFixtureIDs.pinky))
        model.prepare(with: wall)
        let reader = UUID()
        model.offerSetters([member(reader, "Me")], reader: reader)
        #expect(model.selectedSetters.isEmpty && model.setterList == nil)
        let untouched = SetterRequest.revise(model.draft(isDraft: false), original: model.original, wallId: WallFixtureIDs.wide, requestId: UUID())
        #expect(untouched.2["setters"] == nil)
        model.setSetter(reader, on: true)
        let ticked = SetterRequest.revise(model.draft(isDraft: false), original: model.original, wallId: WallFixtureIDs.wide, requestId: UUID())
        #expect(ticked.2["setters"] == .array([.string(WallPaths.id(reader))]))
    }

    @Test func aReviseLooksAtEveryPanelWithPicksBeforeSaving() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .revise(WallFixtureIDs.pinky))
        model.prepare(with: wall)
        let grid = try #require(model.grid)
        #expect(grid.panels.count == 2)
        let shown = try #require(model.shownPanel)
        let other = try #require(grid.panels.first { $0 != shown })
        // A hold on the panel not shown yet (picked already or not, it counts).
        let elsewhere = try #require(grid.pickable(on: other).first)
        model.choose(.top, for: elsewhere.id)
        let unseen = try #require(model.unseenPicks)
        #expect(unseen.panel == other && unseen.count >= 1)
        #expect(model.label(of: other) == "Panel \((grid.panels.firstIndex(of: other) ?? 0) + 1)/2")
        #expect(model.picksOnOtherPanels >= 1)
        model.show(other)
        #expect(model.unseenPicks == nil)
    }
}

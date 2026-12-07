import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct TextsCommentsParityTests {
    @Test func commentsShowNewestFirst() {
        let author = FeedActor(id: UUID(), name: "Ann", hasAvatar: false, avatarSha: nil)
        let boulder = UUID()
        let old = CommentsDocumentComment(id: UUID(), boulderId: boulder, author: author, text: "old", createdAt: Date(timeIntervalSince1970: 1))
        let new = CommentsDocumentComment(id: UUID(), boulderId: boulder, author: author, text: "new", createdAt: Date(timeIntervalSince1970: 2))
        #expect(BoulderComments.newestFirst([old, new]).map(\.text) == ["new", "old"])
        #expect(BoulderComments.pageSize == 10)
    }

    @Test func theVisitorLinkSaysUntilWhenAndOnce() {
        let note = WallLinkActions.visitNote(expiresAt: Date(timeIntervalSince1970: 86_400))
        #expect(note.hasPrefix("Whoever opens this link first can look around the wall as a guest, read-only, until "))
        #expect(note.hasSuffix(". It works once."))
        #expect(WallLinkActions.visitNote(expiresAt: nil)
            == "Whoever opens this link first can look around the wall as a guest, read-only. It works once.")
    }

    @Test func aReviseTheReaderMayNotMakeSaysWhoMay() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .revise(WallFixtureIDs.pinky))
        model.prepare(with: wall)
        model.refuseIfNotEditable(nil)
        #expect(model.state == .ready)
        let meta = BoulderMeta(
            boulderId: WallFixtureIDs.pinky, createdByUserId: nil, setterIds: [], hasBetaVideo: false, needsReview: false,
            canEdit: false)
        model.refuseIfNotEditable([WallFixtureIDs.pinky: meta])
        #expect(model.state == .failed("Only the creator, a setter, or a wall admin can edit this boulder."))
    }

    @Test func aGoneBoulderSaysSo() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .revise(UUID()))
        model.prepare(with: wall)
        #expect(model.state == .failed("This boulder no longer exists."))
    }

    @Test func picksOnOtherPanelsAreCountedPerPanel() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .revise(WallFixtureIDs.pinky))
        model.prepare(with: wall)
        let others = model.picksByOtherPanel
        #expect(others.reduce(0) { $0 + $1.count } == model.picksOnOtherPanels)
        #expect(!others.contains { $0.panel == model.shownPanel })
    }
}

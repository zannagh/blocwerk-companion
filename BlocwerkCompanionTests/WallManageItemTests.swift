import Foundation
import Testing
@testable import Blocwerk

/// The overview's "Manage this wall" rows by role, and what leaving the wall is called.
@MainActor
struct WallManageItemTests {
    @Test func anAdminGetsEveryPage() {
        #expect(WallManageItem.rows(isAdmin: true, mayEditHolds: true, hasPreparedPhotos: false) == WallManageItem.allCases)
    }

    @Test func aModeratorGetsTheHoldPagesOnly() {
        #expect(WallManageItem.rows(isAdmin: false, mayEditHolds: true, hasPreparedPhotos: true) == [.editHolds, .linkHolds])
    }

    @Test func aPlainMemberRunsNothing() {
        #expect(WallManageItem.rows(isAdmin: false, mayEditHolds: false, hasPreparedPhotos: true).isEmpty)
        #expect(WallManageItem.rows(isAdmin: nil, mayEditHolds: false, hasPreparedPhotos: false).isEmpty)
    }

    @Test func preparedPhotosCanBeContinuedWhileTheRoleIsNotKnown() {
        #expect(WallManageItem.rows(isAdmin: nil, mayEditHolds: false, hasPreparedPhotos: true) == [.panelPhotos])
    }

    @Test func everyRowLeadsToItsOwnPageOfTheWall() {
        let wall = UUID()
        let routes = WallManageItem.allCases.map { $0.route(wall) }
        #expect(routes == [.wallSettings(wall), .panelPhotos(wall), .wallScan(wall), .holdEditor(wall), .panelLinks(wall)])
    }

    @Test func theOwnerDeletesAndEveryoneElseLeaves() async throws {
        let owner = UUID()
        let settings = try await StubWallAdminService(source: FixtureWallDataSource(), readerId: owner).settings(WallFixtureIDs.wide)
        #expect(WallEndText.title(settings, readerId: owner, hasFailed: false) == "Delete wall")
        #expect(WallEndText.title(settings, readerId: UUID(), hasFailed: false) == "Leave wall")
        #expect(WallEndText.title(settings, readerId: nil, hasFailed: false) == "Leave wall")
        #expect(WallEndText.title(nil, readerId: owner, hasFailed: false) == nil)
        #expect(WallEndText.title(nil, readerId: owner, hasFailed: true) == "Leave wall")
    }
}

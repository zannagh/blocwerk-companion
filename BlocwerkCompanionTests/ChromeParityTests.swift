import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct ChromeParityTests {
    // MARK: Tab resets

    @Test func eachTabCountsItsOwnResets() {
        let resets = TabResets()
        #expect(resets.count(.walls) == 0)
        resets.reset(.walls)
        resets.reset(.walls)
        resets.reset(.tools)
        #expect(resets.count(.walls) == 2)
        #expect(resets.count(.tools) == 1)
        #expect(resets.count(.profile) == 0)
    }

    // MARK: The update notice

    private func beacon(_ json: String) throws -> AliveBeacon {
        try DocumentDecoder.decode(AliveBeacon.self, from: Data(json.utf8))
    }

    @Test func theBeaconReadsTheWebsShape() throws {
        let announced = try beacon(
            #"{"instanceId":"abc","startedAt":"2026-11-29T10:00:00Z","announcement":true,"message":"Back in five minutes.","expiresAt":"2999-01-01T00:00:00Z","minimumClientSchema":3}"#)
        #expect(announced.maintenance()?.message == "Back in five minutes.")
        let quiet = try beacon(#"{"instanceId":"abc","startedAt":"2026-11-29T10:00:00Z","announcement":false,"message":null,"expiresAt":null,"minimumClientSchema":3}"#)
        #expect(quiet.maintenance() == nil)
    }

    @Test func anAnnouncementThatRanOutIsNotShownAndABlankMessageBecomesTheDefault() throws {
        let over = try beacon(#"{"instanceId":"a","announcement":true,"message":"Soon","expiresAt":"2000-01-01T00:00:00Z"}"#)
        #expect(over.maintenance() == nil)
        let blank = try beacon(#"{"instanceId":"a","announcement":true,"message":"  ","expiresAt":"2999-01-01T00:00:00Z"}"#)
        #expect(blank.maintenance() == SyncMaintenance(message: nil))
    }

    @Test func theNoticeOutranksTheQueueButNotAMissingConnection() {
        let notice = SyncMaintenance(message: nil)
        let updating = SyncSummary.make(from: SyncSnapshot(pending: 2, maintenance: notice))
        #expect(updating?.label == "Blocwerk is updating…")
        #expect(updating?.isUrgent == true)
        #expect(updating?.needsSignIn == false)
        #expect(SyncSummary.make(from: SyncSnapshot(isOnline: false, pending: 2, maintenance: notice))?.label == "Offline · 2")
        let own = SyncSummary.make(from: SyncSnapshot(maintenance: SyncMaintenance(message: "Back at noon")))
        #expect(own?.label == "Back at noon")
    }

    @Test func theNoticeHasNoSignInButton() {
        let state = SyncPillState.make(snapshot: SyncSnapshot(maintenance: SyncMaintenance(message: nil)), bubble: nil)
        #expect(state?.showsSignIn == false)
        #expect(state?.isOpenable == true)
        let signIn = SyncPillState.make(snapshot: SyncSnapshot(isSignedIn: false, pending: 1), bubble: nil)
        #expect(signIn?.showsSignIn == true)
    }

    @Test func comingBackOnlineWithChangesWaitingSaysTheyAreUploading() {
        let model = SyncStatusModel()
        model.wait = { _ in try await Task.sleep(for: .seconds(60)) }
        model.update(SyncSnapshot(isOnline: false, pending: 3))
        model.update(SyncSnapshot(isOnline: true, pending: 3))
        #expect(model.bubble?.label == "Uploading 3 changes")
        model.update(SyncSnapshot(isOnline: false))
        model.update(SyncSnapshot(isOnline: true))
        #expect(model.bubble?.label == "Switched to online mode")
    }

    // MARK: Wording

    @Test func aRefusedPageSaysSoInTheWebsWords() {
        #expect(WallDataError.http(403).errorDescription == "You don't have access to this page. Your account isn't allowed to open it. "
            + "If you think it should be, ask the person who runs this Blocwerk.")
        #expect(WallDataError.http(500).errorDescription == "The instance answered 500.")
    }

    @Test func noGuideIsAnEmptyComingSoonCard() {
        #expect(ToolSection.guides.allSatisfy { !$0.tools.isEmpty })
    }

    @Test func theToolsPageHasNoImageStitcher() {
        #expect(ToolSection.tools(scansHolds: true).map(\.title) == ["Scanning"])
        #expect(AppTool(rawValue: "image-stitcher") == nil)
    }

    @Test func theHoldScanShowsOnlyWhereItCanRun() {
        #expect(ToolSection.tools(scansHolds: true).flatMap(\.tools) == [.wallScan, .holdScan])
        #expect(ToolSection.tools(scansHolds: false).flatMap(\.tools) == [.wallScan])
    }

    // MARK: Profile tabs

    @Test func theTopLoggerTabShowsUnlessTheInstanceSaysTheImportIsOff() {
        let off = account(topLoggerImport: false)
        #expect(ProfileSection.available(for: account(topLoggerImport: true)) == [.app, .account, .topLogger])
        #expect(ProfileSection.available(for: account(topLoggerImport: nil)) == [.app, .account, .topLogger])
        #expect(ProfileSection.available(for: off) == [.app, .account])
        #expect(ProfileSection.topLogger.shown(for: off) == .app)
        #expect(ProfileSection.account.shown(for: off) == .account)
    }

    private func account(topLoggerImport: Bool?) -> Account {
        Account(id: UUID(), displayName: "A", email: nil, avatarUrl: nil, keyName: "k", topLoggerImport: topLoggerImport)
    }
}

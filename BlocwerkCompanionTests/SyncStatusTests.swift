import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct SyncStatusTests {
    private func rejection(_ message: String = "No.") -> SyncRejection {
        SyncRejection(id: UUID().uuidString, kind: "Change", message: message)
    }

    // MARK: The lasting state

    @Test func allIsQuietWhenConnectedAndNothingWaits() {
        #expect(SyncSummary.make(from: SyncSnapshot()) == nil)
        #expect(SyncPillState.make(snapshot: SyncSnapshot(), bubble: nil) == nil)
    }

    @Test func theLastingStatesReadAsOnTheWeb() {
        #expect(SyncSummary.make(from: SyncSnapshot(isOnline: false))?.label == "Offline")
        #expect(SyncSummary.make(from: SyncSnapshot(isOnline: false, pending: 2))?.label == "Offline · 2")
        #expect(SyncSummary.make(from: SyncSnapshot(pending: 3))?.label == "Uploading · 3")
        let signIn = SyncSummary.make(from: SyncSnapshot(isSignedIn: false, pending: 1))
        #expect(signIn?.label == "Sign in to sync")
        #expect(signIn?.isUrgent == true)
        #expect(signIn?.detail == "Your session ended. 1 action is saved on this device.")
    }

    @Test func signedOutWithNothingWaitingSaysNothing() {
        #expect(SyncSummary.make(from: SyncSnapshot(isSignedIn: false)) == nil)
    }

    @Test func signInOutranksOfflineAndOfflineOutranksUploading() {
        #expect(SyncSummary.make(from: SyncSnapshot(isOnline: false, isSignedIn: false, pending: 2))?.label == "Sign in to sync")
        #expect(SyncSummary.make(from: SyncSnapshot(isOnline: false, pending: 2))?.tone == .warn)
    }

    // MARK: The pill

    @Test func refusedActionsAreTheLabelWhenNothingElseIsAndABadgeWhenSomethingIs() {
        let alone = SyncPillState.make(snapshot: SyncSnapshot(rejected: [rejection(), rejection()]), bubble: nil)
        #expect(alone?.label == "2 changes could not be saved")
        #expect(alone?.tone == .error)
        #expect(alone?.badge == 0)
        #expect(alone?.showsDismiss == true)
        let offline = SyncPillState.make(snapshot: SyncSnapshot(isOnline: false, rejected: [rejection()]), bubble: nil)
        #expect(offline?.label == "Offline")
        #expect(offline?.badge == 1)
        #expect(offline?.isOpenable == true)
    }

    @Test func theListHasOneLinePerRefusedAction() {
        let state = SyncPillState.make(
            snapshot: SyncSnapshot(rejected: [SyncRejection(id: "a", kind: "Upload", message: "Clip.mov: Too big.")]), bubble: nil)
        #expect(state?.errors == ["Upload: Clip.mov: Too big."])
    }

    @Test func aBubbleTakesTheLabelButNeverOverAnUrgentState() {
        let bubble = SyncBubble.online
        let passing = SyncPillState.make(snapshot: SyncSnapshot(), bubble: bubble)
        #expect(passing?.label == "Switched to online mode")
        #expect(passing?.isOpenable == false)
        let urgent = SyncPillState.make(snapshot: SyncSnapshot(isSignedIn: false, pending: 1), bubble: bubble)
        #expect(urgent?.label == "Sign in to sync")
        #expect(urgent?.showsSignIn == true)
        let uploading = SyncPillState.make(snapshot: SyncSnapshot(pending: 1), bubble: bubble)
        #expect(uploading?.label == "Switched to online mode")
        #expect(uploading?.isOpenable == true)
    }

    // MARK: Bubbles over time

    @Test func theFirstReadingRaisesNoBubble() {
        let model = SyncStatusModel()
        model.update(SyncSnapshot(isOnline: false))
        #expect(model.bubble == nil)
    }

    @Test func goingOfflineAndComingBackRaiseTheirBubbles() {
        let model = SyncStatusModel()
        model.wait = { _ in try await Task.sleep(for: .seconds(60)) }
        model.update(SyncSnapshot())
        model.update(SyncSnapshot(isOnline: false))
        #expect(model.bubble?.label == "Switched to offline mode")
        model.update(SyncSnapshot(isOnline: true))
        #expect(model.bubble?.label == "Switched to online mode")
    }

    @Test func whenTheWaitingChangesGoOutTheyAreCounted() {
        let model = SyncStatusModel()
        model.wait = { _ in try await Task.sleep(for: .seconds(60)) }
        model.update(SyncSnapshot(pending: 3))
        model.update(SyncSnapshot(pending: 0))
        #expect(model.bubble?.label == "3 changes uploaded")
        model.update(SyncSnapshot(pending: 1))
        model.update(SyncSnapshot(pending: 0))
        #expect(model.bubble?.label == "1 change uploaded")
    }

    @Test func aRefusalRaisesItsBubbleAndIsNotPaintedOverByTheUploadedOne() {
        let model = SyncStatusModel()
        model.wait = { _ in try await Task.sleep(for: .seconds(60)) }
        model.update(SyncSnapshot(pending: 2))
        model.update(SyncSnapshot(pending: 1, rejected: [rejection()]))
        #expect(model.bubble?.label == "1 change could not be uploaded")
        model.update(SyncSnapshot(pending: 0, rejected: [rejection()]))
        #expect(model.bubble?.kind == .conflict)
    }

    @Test func aBubbleEndsAfterItsLifetime() async {
        let model = SyncStatusModel()
        model.wait = { _ in }
        model.update(SyncSnapshot())
        model.update(SyncSnapshot(isOnline: false))
        #expect(model.bubble != nil)
        await Task.yield()
        await Task.yield()
        #expect(model.bubble == nil)
    }

    @Test func aScreenCanFlashAPassingMessage() {
        let model = SyncStatusModel()
        model.wait = { _ in try await Task.sleep(for: .seconds(60)) }
        model.flash("TopLogger synced")
        #expect(model.pill?.label == "TopLogger synced")
        #expect(model.pill?.isOpenable == false)
    }

    @Test func thePanelClosesWhenThereIsNothingToOpen() {
        let model = SyncStatusModel()
        model.update(SyncSnapshot(isOnline: false))
        model.isExpanded = true
        model.update(SyncSnapshot())
        #expect(!model.isExpanded)
    }

    // MARK: The sources

    @Test func theSnapshotCountsWaitingMarksAndActiveUploadsOfTheActiveInstance() throws {
        let instance = URL(string: "https://x.test")!
        let partition = WallCaches.partition(for: instance)
        let queue = MarkQueue(writer: UnsentMarkWriter(), file: nil)
        queue.wait = { _ in throw CancellationError() }
        queue.add(QueuedMark(wallId: UUID(), boulderId: UUID(), action: .setFavorite(true)))
        var active = try UploadTestKit.job()
        active.state = .uploading
        var other = try UploadTestKit.job(instance: "elsewhere")
        other.state = .uploading
        var refused = try UploadTestKit.job()
        refused.state = .failed(message: "Too big.", permanent: true)
        var retryable = try UploadTestKit.job()
        retryable.state = .failed(message: "Offline.", permanent: false)
        let sam = MarkReader(accountId: UUID(), keyTag: "sam")
        var alexs = try UploadTestKit.job()
        alexs.state = .failed(message: "Too big.", permanent: true)
        alexs.setOwner(MarkReader(accountId: UUID(), keyTag: "alex"))
        let own = [active, other, refused, retryable].map { job in
            var job = job
            job.setOwner(sam)
            return job
        }
        let snapshot = SyncSources.read(
            instance: instance, isSignedIn: true, isOnline: true, queue: queue, reader: sam, jobs: own + [alexs])
        #expect(partition == active.instance)
        #expect(snapshot.pending == 2)
        #expect(snapshot.rejected.map(\.kind) == ["Upload"])
        #expect(snapshot.rejected.first?.message == "Clip: Too big.")
    }

    @Test func aRefusedChangeIsListedUntilDismissed() async {
        let instance = URL(string: "https://x.test")!
        let queue = MarkQueue(writer: RefusingMarkWriter(), file: nil)
        queue.add(QueuedMark(wallId: UUID(), boulderId: UUID(), action: .setFavorite(true)))
        await queue.settle()
        let listed = SyncSources.read(instance: instance, isSignedIn: true, isOnline: true, queue: queue, jobs: [])
        #expect(listed.rejected.map(\.message) == ["Refused."])
        #expect(listed.pending == 0)
        queue.dismissFailure()
        #expect(SyncSources.read(instance: instance, isSignedIn: true, isOnline: true, queue: queue, jobs: []).rejected.isEmpty)
    }

    @Test func noInstanceMeansNothingToReport() {
        let snapshot = SyncSources.read(instance: nil, isSignedIn: false, isOnline: true, queue: nil, jobs: [])
        #expect(snapshot == SyncSnapshot(isOnline: true, isSignedIn: false, pending: 0, rejected: []))
    }

    @Test func theMonitorKeepsWhatItIsTold() {
        let monitor = ConnectivityMonitor()
        #expect(monitor.isOnline)
        monitor.set(isOnline: false)
        #expect(!monitor.isOnline)
    }
}

/// A mark writer that refuses everything, so the queue keeps a reason.
private struct RefusingMarkWriter: MarkWriter {
    func send(_ mark: QueuedMark) async -> MarkOutcome {
        .permanent("Refused.")
    }
}

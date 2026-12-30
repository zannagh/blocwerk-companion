import Foundation
import Observation

/// Apply and the run around it: reads what Apply would do, waits while a step works (the summary made again, the check
/// against the new 3D model, the apply itself), applies exactly the version that was read, and follows the run to done.
/// A refusal while the run still waits for its review, naming the same version, is a step still holding the wall: tried
/// again with backoff. Another version, or a run that moved on (applied elsewhere, discarded), is read again and shown,
/// never applied blind.
@MainActor
@Observable
final class UpdateApplyModel {
    let wallId: UUID
    let runId: UUID
    private(set) var run: UpdateRunState?
    private(set) var read: RefreshSummaryRead?
    private(set) var isApplying = false
    private(set) var notice: String?
    private(set) var failure: String?
    private(set) var isDiscarded = false
    private(set) var isDiscarding = false
    private var askedRecheck = false
    private var isFollowing = false
    private var asked: AsyncStream<Void>.Continuation?
    /// The version an accepted Apply named, until following sees the run apply it (or go back to its review).
    private var appliedVersion: String?
    /// Waits between reads; tests pass one that does not sleep.
    var pause: @Sendable (Duration) async -> Void = { try? await Task.sleep(for: $0) }
    static let backoff: [Duration] = [.seconds(5), .seconds(10), .seconds(20), .seconds(40), .seconds(60), .seconds(60)]
    /// Following stops after this many reads in a row failed, and says so.
    static let followFailureLimit = 5
    /// Reads of an accepted Apply the background has not picked up, about ten minutes, before following gives up on it.
    static let applyWaitLimit = 200

    init(wallId: UUID, runId: UUID) {
        self.wallId = wallId
        self.runId = runId
    }

    var summary: RefreshSummary? {
        read?.summary
    }

    var isFinished: Bool {
        guard let status = run?.status else {
            return false
        }
        return status >= UpdateRunState.done
    }

    /// Training photos are offered for an update that went live, not for one that failed or was thrown away.
    var offersTraining: Bool {
        !isDiscarded && run?.status == UpdateRunState.done
    }

    /// Apply may run: the summary is ready for this version and nothing else is in flight.
    func mayApply(writing: Bool) -> Bool {
        guard let read, let run else {
            return false
        }
        return read.canApply && read.decisionsVersion != nil && run.waitsForReview && !run.summaryUpdating
            && !run.check3DPending && !writing && !isApplying && !isDiscarding && appliedVersion == nil
    }

    func load(_ client: APIClient?) async {
        guard let client else {
            return
        }
        do {
            run = try await client.updateRun(wallId, runId: runId)
            read = try await client.updateSummary(wallId, runId: runId)
            failure = nil
            if run?.check3DPending == true, !askedRecheck {
                askedRecheck = true
                _ = try? await client.recheckUpdate(wallId, runId: runId)
            }
        } catch is CancellationError {
            return
        } catch {
            failure = UpdateReviewErrors.message(for: error)
        }
    }

    /// Reads again while a step is working, until the run settles, the view goes away, or too many reads in a row failed.
    func follow(_ client: APIClient?) async {
        guard !isFollowing else {
            return
        }
        isFollowing = true
        defer { isFollowing = false }
        var failures = 0
        var waits = 0
        while !Task.isCancelled, let run, run.isWorking || run.summaryUpdating || run.check3DPending || waitsForApply(run) {
            waits += waitsForApply(run) ? 1 : 0
            if waits > Self.applyWaitLimit {
                appliedVersion = nil
                failure = nil
                notice = UpdateApplyCopy.applyNotPickedUp
                return
            }
            await pause(.seconds(3))
            await load(client)
            failures = failure == nil ? 0 : failures + 1
            if failures >= Self.followFailureLimit, !Task.isCancelled {
                failure = UpdateApplyCopy.stoppedFollowing
                appliedVersion = nil
                return
            }
        }
        if !Task.isCancelled {
            settleApply()
        }
    }

    /// The view's task: follows now, then again each time `askToFollow` is called, until the task is cancelled.
    func followWhenAsked(_ client: APIClient?) async {
        let (asks, continuation) = AsyncStream.makeStream(of: Void.self, bufferingPolicy: .bufferingNewest(1))
        asked = continuation
        defer {
            continuation.finish()
            asked = nil
        }
        await follow(client)
        for await _ in asks {
            await load(client)
            await follow(client)
        }
    }

    /// Read the run again and follow it, on the view's task (an answer was saved, or the page was pulled).
    func askToFollow() {
        asked?.yield()
    }

    func apply(_ client: APIClient?) async {
        guard let client, let version = read?.decisionsVersion, !isApplying else {
            return
        }
        isApplying = true
        notice = nil
        defer { isApplying = false }
        for wait in [Duration.zero] + Self.backoff {
            await pause(wait)
            switch await send(client, version) {
            case .accepted:
                // Followed to done on the page's task, which ends when the page closes.
                appliedVersion = version
                notice = nil
                await load(client)
                askToFollow()
                return
            case .refused(let message, let current, let status)
                where status == UpdateRunState.readyToApply && current == version:
                // The wall is held by another step (the 3D re-check): the same version, a moment later.
                notice = message
            case .refused(let message, _, _):
                // The summary changed, the run moved on (applied on another device, discarded), or the refusal names
                // no version (the wall's current run may be another one): read where it is.
                notice = message
                await load(client)
                askToFollow()
                return
            case nil:
                await settleAfterLostApply(client)
                return
            }
        }
    }

    func discard(_ client: APIClient?) async {
        guard let client, !isDiscarding else {
            return
        }
        isDiscarding = true
        defer { isDiscarding = false }
        do {
            try await client.discardUpdate(wallId, runId: runId)
            isDiscarded = true
        } catch {
            failure = UpdateReviewErrors.message(for: error)
        }
    }

    private func send(_ client: APIClient, _ version: String) async -> UpdateApplyOutcome? {
        do {
            return try await client.applyUpdate(wallId, runId: runId, decisionsVersion: version)
        } catch {
            failure = UpdateReviewErrors.message(for: error)
            return nil
        }
    }

    /// The Apply got no answer (a timeout, a lost connection) but may have reached the instance: read where the run is
    /// and let the page follow it. Still waiting for its review means it did not arrive, and the error stays shown.
    private func settleAfterLostApply(_ client: APIClient) async {
        let lost = failure
        await load(client)
        if run?.waitsForReview == true, failure == nil {
            failure = lost
        }
        askToFollow()
    }

    /// An accepted Apply the background has not picked up yet: the run still waits, on the version that was applied.
    private func waitsForApply(_ run: UpdateRunState) -> Bool {
        appliedVersion != nil && run.waitsForReview && read?.decisionsVersion == appliedVersion
    }

    /// After an accepted Apply settled. Back at "ready to apply" means the decisions changed before it ran: nothing was
    /// promoted, and the new summary is shown to be checked again.
    private func settleApply() {
        guard appliedVersion != nil, let run else {
            return
        }
        appliedVersion = nil
        if run.waitsForReview {
            notice = run.error ?? APIClient.applyRefused
        }
    }
}

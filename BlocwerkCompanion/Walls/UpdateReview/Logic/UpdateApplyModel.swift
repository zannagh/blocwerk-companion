import Foundation
import Observation

/// Apply and the run around it: reads what Apply would do, waits while a step works (the summary made again, the check
/// against the new 3D model, the apply itself), applies exactly the version that was read, and follows the run to done.
/// A refusal that names the same version is a step still holding the wall: tried again with backoff. Another version
/// means the update changed: read again and shown, never applied blind.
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
    private var askedRecheck = false
    private var isFollowing = false
    /// Waits between reads; tests pass one that does not sleep.
    var pause: @Sendable (Duration) async -> Void = { try? await Task.sleep(for: $0) }
    static let backoff: [Duration] = [.seconds(5), .seconds(10), .seconds(20), .seconds(40), .seconds(60), .seconds(60)]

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

    /// Apply may run: the summary is ready for this version and nothing else is in flight.
    func mayApply(writing: Bool) -> Bool {
        guard let read, let run else {
            return false
        }
        return read.canApply && read.decisionsVersion != nil && run.waitsForReview && !run.summaryUpdating
            && !run.check3DPending && !writing && !isApplying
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

    /// Reads again while a step is working, until the run settles (or the view goes away).
    func follow(_ client: APIClient?) async {
        guard !isFollowing else {
            return
        }
        isFollowing = true
        defer { isFollowing = false }
        while !Task.isCancelled, let run, run.isWorking || run.summaryUpdating || run.check3DPending {
            await pause(.seconds(3))
            await load(client)
        }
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
                await settleAfterApply(client, version)
                return
            case .refused(let message, let current) where current == nil || current == version:
                // The wall is held by another step (the 3D re-check): the same version, a moment later.
                notice = message
            case .refused(let message, _):
                notice = message
                await load(client)
                return
            case nil:
                return
            }
        }
    }

    func discard(_ client: APIClient?) async {
        guard let client else {
            return
        }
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

    /// Follows the background apply. Back at "ready to apply" means the decisions changed before it ran: nothing was
    /// promoted, and the new summary is shown to be checked again.
    private func settleAfterApply(_ client: APIClient, _ version: String) async {
        notice = nil
        await load(client)
        // At most about ten minutes; the run stays readable from the wall's banner after that.
        for _ in 0..<200 {
            guard !Task.isCancelled, let run,
                  run.status == UpdateRunState.applying || (run.waitsForReview && read?.decisionsVersion == version)
            else {
                break
            }
            await pause(.seconds(3))
            await load(client)
        }
        if run?.waitsForReview == true {
            notice = run?.error ?? APIClient.applyRefused
        }
    }
}

import Foundation
import Observation

/// One panel's re-detect: starts the plan, polls it until it is ready, holds the answer to each card, applies the
/// accepted ones, or discards the plan. Nothing is written until Apply.
@MainActor
@Observable
final class RedetectModel {
    let wallId: UUID
    let panelId: UUID
    private let client: APIClient
    private let pollEvery: Duration
    private let pollCap: Duration
    private let pollLimit: Duration
    private(set) var planId: UUID?
    private(set) var plan: RedetectPlan?
    /// The panel's stored holds, read when the plan was ready (the editor's own may have unsaved changes); empty when that failed.
    private var stored: [UUID: PanelHold] = [:]
    /// Each card's answer: true accept, false keep; missing while not answered.
    var answers: [String: Bool] = [:]
    private(set) var failure: String?
    /// Why the last Apply did not go through; the review and its answers stay for another try.
    private(set) var applyFailure: String?
    private(set) var done: String?
    private(set) var isBusy = false

    init(
        wallId: UUID, panelId: UUID, client: APIClient,
        pollEvery: Duration = .seconds(1), pollCap: Duration = .seconds(8), pollLimit: Duration = .seconds(180)
    ) {
        self.wallId = wallId
        self.panelId = panelId
        self.client = client
        self.pollEvery = pollEvery
        self.pollCap = pollCap
        self.pollLimit = pollLimit
    }

    var accepted: [String] {
        (plan?.proposals ?? []).filter { answers[$0.key] == true }.map(\.key)
    }

    /// The safe cards not answered yet, which the bulk step accepts.
    var openSafe: [RedetectProposal] {
        (plan?.proposals ?? []).filter { $0.safe && answers[$0.key] == nil }
    }

    func start() async {
        isBusy = true
        defer { isBusy = false }
        do {
            let started = try await client.startRedetect(wallId, panelId: panelId)
            planId = started.planId
            let state = try await poll(started)
            if let ready = state.plan {
                let holds = try? await client.panelHolds(wallId, panelId: panelId)
                stored = Dictionary((holds ?? []).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
                plan = ready
            } else {
                failure = state.message ?? "Re-detect failed."
            }
        } catch is CancellationError {
            return
        } catch RedetectWait.tooLong {
            failure = "Re-detect is taking longer than usual. Close this and try again in a while."
            await discard()
        } catch {
            failure = Self.message(for: error)
        }
    }

    /// Polls until the plan is no longer running: waits double each time (from `pollEvery`, at most `pollCap`) or as
    /// long as the instance asks, and gives up after `pollLimit` in all.
    private func poll(_ started: RedetectState) async throws -> RedetectState {
        var state = started
        var wait = pollEvery
        var waited = Duration.zero
        while state.isRunning {
            guard waited < pollLimit else {
                throw RedetectWait.tooLong
            }
            // The last wait ends at the limit, not after it.
            let nap = min(wait, pollLimit - waited)
            try await Task.sleep(for: nap)
            waited += nap
            let (next, asked) = try await client.redetect(wallId, panelId: panelId, planId: state.planId)
            state = next
            wait = asked ?? min(wait * 2, pollCap)
        }
        return state
    }

    /// The card's two pictures; nil when something they need was not read.
    func pictures(of proposal: RedetectProposal) -> RedetectPictures? {
        plan.flatMap { RedetectPictures.of(proposal, in: $0, holds: stored) }
    }

    func acceptSafe() {
        for proposal in openSafe {
            answers[proposal.key] = true
        }
    }

    @discardableResult
    func apply() async -> Bool {
        guard let planId, !isBusy else {
            return false
        }
        isBusy = true
        defer { isBusy = false }
        do {
            done = RedetectText.applied(try await client.applyRedetect(wallId, panelId: panelId, planId: planId, accepted: accepted))
            applyFailure = nil
            self.planId = nil
            return true
        } catch {
            applyFailure = Self.message(for: error)
            return false
        }
    }

    /// Closing without applying forgets the plan on the instance.
    func discard() async {
        if let planId {
            self.planId = nil
            await client.discardRedetect(wallId, panelId: panelId, planId: planId)
        }
    }

    static func message(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.unauthorized: "This device was signed out. Sign in again to re-detect."
        // The instance says why when the panel or plan is gone; a bare 404 is a wall this account cannot edit, or an
        // instance without re-detect for the app.
        case APIError.status(404): "This panel cannot be re-detected from the app: it is not on a wall you edit, or the instance is too old for it."
        default: "Could not reach the instance. Check your connection and try again."
        }
    }
}
